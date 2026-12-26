import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException, AuthPKCEGrantCodeExchangeError;

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

enum AuthCallbackStatus { processing, success, signInNeeded, expired, error }

class AuthCallbackState {
  final AuthCallbackStatus status;
  final String? message;
  final String? email;

  const AuthCallbackState({
    this.status = AuthCallbackStatus.processing,
    this.message,
    this.email,
  });

  AuthCallbackState copyWith({
    AuthCallbackStatus? status,
    String? message,
    String? email,
  }) {
    return AuthCallbackState(
      status: status ?? this.status,
      message: message ?? this.message,
      email: email ?? this.email,
    );
  }
}

enum AuthCallbackOutcome {
  success,

  /// The address is confirmed, but this device cannot sign in with the link.
  signInNeeded,
  expired,
  error,
}

class AuthCallbackHandlerResult {
  final AuthCallbackOutcome outcome;
  final String? message;

  const AuthCallbackHandlerResult(this.outcome, {this.message});
}

typedef AuthCallbackHandler =
  Future<AuthCallbackHandlerResult> Function(Uri uri);

final authCallbackHandlerProvider = Provider<AuthCallbackHandler>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  return (Uri uri) async {
    debugPrint('AuthCallbackHandler process uri: ${_describeUri(uri)}');
    if (!config.isConfigured || config.client == null) {
      return const AuthCallbackHandlerResult(
        AuthCallbackOutcome.error,
        message: 'Supabase nincs konfigurálva',
      );
    }

    try {
      await config.client!.auth.getSessionFromUrl(uri);
      return const AuthCallbackHandlerResult(AuthCallbackOutcome.success);
    } on AuthException catch (error) {
      debugPrint(
        'AuthCallbackHandler AuthException code=${error.code} status=${error.statusCode}',
      );
      if (_isConfirmedWithoutSession(uri, error)) {
        return const AuthCallbackHandlerResult(
          AuthCallbackOutcome.signInNeeded,
        );
      }
      if (_isExpiredDeepLink(error)) {
        return AuthCallbackHandlerResult(
          AuthCallbackOutcome.expired,
          message: error.message,
        );
      }
      return AuthCallbackHandlerResult(
        AuthCallbackOutcome.error,
        message: error.message,
      );
    } catch (error) {
      debugPrint('AuthCallbackHandler exception: $error');
      return AuthCallbackHandlerResult(
        AuthCallbackOutcome.error,
        message: error.toString(),
      );
    }
  };
});

/// The server confirms the address before it opens the link, so these are not
/// failures. The link of a registration signs in only where the user signed up,
/// and the link of a repeated email (with a token in the fragment) nowhere.
bool _isConfirmedWithoutSession(Uri uri, AuthException error) =>
    uri.queryParameters.containsKey('code')
    ? error.message.startsWith('Code verifier could not be found')
    : error is AuthPKCEGrantCodeExchangeError &&
          Uri.splitQueryString(uri.fragment).containsKey('access_token');

bool _isExpiredDeepLink(AuthException error) {
  final message = error.message.toLowerCase();
  final code = error.code?.toLowerCase();
  final statusCode = error.statusCode;

  return message.contains('expired') ||
      message.contains('invalid') ||
      message.contains('access_denied') ||
      code == 'access_denied' ||
      statusCode == '403';
}

class AuthCallbackNotifier extends StateNotifier<AuthCallbackState> {
  AuthCallbackNotifier(this._ref) : super(const AuthCallbackState());

  final Ref _ref;
  String? _lastProcessedUri;

  Future<void> process(Uri uri) async {
    final email = uri.queryParameters['email'];
    final uriString = uri.toString();
    if (_lastProcessedUri == uriString &&
        state.status != AuthCallbackStatus.processing) {
      return;
    }

    _lastProcessedUri = uriString;
    state = AuthCallbackState(
      status: AuthCallbackStatus.processing,
      email: email,
    );

    final handler = _ref.read(authCallbackHandlerProvider);
    final result = await handler(uri);
    debugPrint(
      'AuthCallbackHandler outcome: ${result.outcome}${result.message != null ? ', message=${result.message}' : ''}',
    );
    final nextStatus = _mapOutcomeToStatus(result.outcome);

    state = state.copyWith(
      status: nextStatus,
      message: result.message,
      email: email,
    );
  }

  AuthCallbackStatus _mapOutcomeToStatus(AuthCallbackOutcome outcome) {
    switch (outcome) {
      case AuthCallbackOutcome.success:
        return AuthCallbackStatus.success;
      case AuthCallbackOutcome.signInNeeded:
        return AuthCallbackStatus.signInNeeded;
      case AuthCallbackOutcome.expired:
        return AuthCallbackStatus.expired;
      case AuthCallbackOutcome.error:
        return AuthCallbackStatus.error;
    }
  }
}

String _describeUri(Uri uri) {
  final queryKeys = uri.queryParameters.keys.toList();
  final fragmentKeys = _extractFragmentKeyNames(uri.fragment);
  final queryPart =
      queryKeys.isEmpty ? 'none' : queryKeys.join(', ');
  final fragmentPart =
      fragmentKeys.isEmpty ? 'none' : fragmentKeys.join(', ');
  return 'path=${uri.path}, queryKeys=[$queryPart], fragmentKeys=[$fragmentPart]';
}

List<String> _extractFragmentKeyNames(String fragment) {
  if (fragment.isEmpty) return [];
  return fragment
      .split('&')
      .map((segment) => segment.split('=').first)
      .where((key) => key.isNotEmpty)
      .toList();
}
final authCallbackProvider =
    StateNotifierProvider<AuthCallbackNotifier, AuthCallbackState>(
      (ref) => AuthCallbackNotifier(ref),
    );
