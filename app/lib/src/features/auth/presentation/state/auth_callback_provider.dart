import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

enum AuthCallbackStatus {
  processing,
  success,

  /// The address is confirmed, but this device cannot sign in with the link.
  signInNeeded,

  /// Expired or used already, the server does not tell which.
  expired,
  tooManyRequests,
  connection,
  error,
}

class AuthCallbackState {
  final AuthCallbackStatus status;
  final String? email;

  const AuthCallbackState({
    this.status = AuthCallbackStatus.processing,
    this.email,
  });
}

/// Uses up the link of the confirmation email.
typedef AuthCallbackHandler = Future<AuthCallbackStatus> Function(Uri uri);

final authCallbackHandlerProvider = Provider<AuthCallbackHandler>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return (Uri uri) async {
    if (client == null) return AuthCallbackStatus.error;
    try {
      // A registration on the website sends a `token_hash`, which works in any
      // browser. One in the app sends a `code`, which signs in only there.
      final tokenHash = uri.queryParameters['token_hash'];
      if (tokenHash != null) {
        await client.auth.verifyOTP(type: OtpType.signup, tokenHash: tokenHash);
      } else {
        await client.auth.getSessionFromUrl(uri);
      }
      return AuthCallbackStatus.success;
    } on AuthException catch (error) {
      debugPrint(
        'Confirming the address failed: ${error.code} ${error.statusCode}',
      );
      return _statusOf(uri, error);
    } catch (error) {
      debugPrint('Confirming the address failed: ${error.runtimeType}');
      return AuthCallbackStatus.error;
    }
  };
});

AuthCallbackStatus _statusOf(Uri uri, AuthException error) {
  if (error is AuthRetryableFetchException) {
    return AuthCallbackStatus.connection;
  }
  if (error.code == 'over_request_rate_limit') {
    return AuthCallbackStatus.tooManyRequests;
  }
  if (_isConfirmedWithoutSession(uri)) return AuthCallbackStatus.signInNeeded;
  if (uri.queryParameters.containsKey('token_hash') || _isExpired(error)) {
    return AuthCallbackStatus.expired;
  }
  return AuthCallbackStatus.error;
}

/// The server confirms the address before it adds a code or a token to the
/// link, so whatever goes wrong with those, the user can sign in.
bool _isConfirmedWithoutSession(Uri uri) =>
    uri.queryParameters.containsKey('code') ||
    Uri.splitQueryString(uri.fragment).containsKey('access_token');

bool _isExpired(AuthException error) {
  final message = error.message.toLowerCase();
  final code = error.code?.toLowerCase();

  return message.contains('expired') ||
      message.contains('invalid') ||
      message.contains('access_denied') ||
      code == 'access_denied' ||
      error.statusCode == '403';
}

class AuthCallbackNotifier extends StateNotifier<AuthCallbackState> {
  AuthCallbackNotifier(this._ref) : super(const AuthCallbackState());

  final Ref _ref;
  String? _lastProcessedUri;

  /// Does nothing when the link has been processed, unless [isRetry].
  Future<void> process(Uri uri, {bool isRetry = false}) async {
    final uriString = uri.toString();
    if (!isRetry &&
        _lastProcessedUri == uriString &&
        state.status != AuthCallbackStatus.processing) {
      return;
    }

    _lastProcessedUri = uriString;
    final email = uri.queryParameters['email'];
    state = AuthCallbackState(email: email);
    final status = await _ref.read(authCallbackHandlerProvider)(uri);
    if (mounted) state = AuthCallbackState(status: status, email: email);
  }
}

final authCallbackProvider =
    StateNotifierProvider<AuthCallbackNotifier, AuthCallbackState>(
      (ref) => AuthCallbackNotifier(ref),
    );
