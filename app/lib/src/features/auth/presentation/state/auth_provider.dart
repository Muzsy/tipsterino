import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthException,
        AuthRetryableFetchException,
        AuthState,
        Session,
        SignOutScope;

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/app/startup/post_auth_startup_provider.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, offline }

class AuthViewState {
  final AuthStatus status;
  final Session? session;
  const AuthViewState({required this.status, this.session});
}

enum SignInFailure {
  /// Wrong email or wrong password; the server does not tell which.
  invalidCredentials,
  emailNotConfirmed,
  tooManyRequests,

  /// By a decision of the staff.
  suspended,
  connection,
  other,
}

class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final SignInFailure reason;

  @override
  String toString() => 'AuthFailure(${reason.name})';
}

class AuthNotifier extends StateNotifier<AuthViewState> {
  AuthNotifier(this._ref, {AuthViewState? initialState, bool autoListen = true})
    : super(initialState ?? const AuthViewState(status: AuthStatus.unknown)) {
    _stateController.add(state);
    if (autoListen) {
      _listenAuthChanges();
    }
  }

  final Ref _ref;
  StreamSubscription<AuthState>? _authSubscription;
  final StreamController<AuthViewState> _stateController =
      StreamController<AuthViewState>.broadcast();

  Stream<AuthViewState> get stateStream => _stateController.stream;

  void _listenAuthChanges() {
    final config = _ref.read(supabaseConfigProvider);
    if (!config.isConfigured || config.client == null) {
      _updateState(const AuthViewState(status: AuthStatus.offline));
      return;
    }

    final client = config.client!;
    final session = client.auth.currentSession;
    if (session != null) {
      _handleAuthenticated(session);
    } else {
      _updateState(const AuthViewState(status: AuthStatus.unauthenticated));
    }

    _authSubscription = client.auth.onAuthStateChange.listen((data) {
      final currentSession = data.session;
      if (currentSession != null) {
        _handleAuthenticated(currentSession);
      } else {
        _updateState(const AuthViewState(status: AuthStatus.unauthenticated));
      }
    });
  }

  Future<void> signIn({required String email, required String password}) async {
    final config = _ref.read(supabaseConfigProvider);
    if (!config.isConfigured || config.client == null) {
      throw const AuthFailure(SignInFailure.other);
    }

    try {
      await config.client!.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthRetryableFetchException {
      throw const AuthFailure(SignInFailure.connection);
    } on AuthException catch (error) {
      throw AuthFailure(switch (error.code) {
        'invalid_credentials' => SignInFailure.invalidCredentials,
        'email_not_confirmed' => SignInFailure.emailNotConfirmed,
        'over_request_rate_limit' => SignInFailure.tooManyRequests,
        'user_banned' => SignInFailure.suspended,
        _ => SignInFailure.other,
      });
    }
  }

  Future<void> signOut() async {
    final config = _ref.read(supabaseConfigProvider);
    if (!config.isConfigured || config.client == null) {
      _updateState(const AuthViewState(status: AuthStatus.unauthenticated));
      return;
    }

    await config.client!.auth.signOut();
    _updateState(const AuthViewState(status: AuthStatus.unauthenticated));
  }

  /// Forgets the session after the account was deleted on the server.
  Future<void> signOutLocally() async {
    try {
      await _ref
          .read(supabaseConfigProvider)
          .client
          ?.auth
          .signOut(scope: SignOutScope.local);
    } catch (error) {
      debugPrint('Signing out of the deleted account failed: $error');
    }
    _updateState(const AuthViewState(status: AuthStatus.unauthenticated));
  }

  void _handleAuthenticated(Session session) {
    // Before anything subscribes for this user. The Supabase client itself
    // forgets it after a password reset link, and then no change arrives.
    final realtime = _ref.read(supabaseConfigProvider).client?.realtime;
    if (realtime != null) unawaited(realtime.setAuth(session.accessToken));
    _updateState(
      AuthViewState(status: AuthStatus.authenticated, session: session),
    );
    _runPostAuthInit(session);
  }

  void _runPostAuthInit(Session session) {
    final notifier = _ref.read(postAuthStartupProvider.notifier);
    unawaited(notifier.runIfNeeded(session));
  }

  void _updateState(AuthViewState next) {
    state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _stateController.close();
    super.dispose();
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthViewState>(
  (ref) => AuthNotifier(ref),
);

/// Id of the signed-in user. Does not change when only the token is refreshed.
final currentUserIdProvider = Provider<String?>(
  (ref) =>
      ref.watch(authNotifierProvider.select((state) => state.session?.user.id)),
);

class AuthRefreshNotifier extends ChangeNotifier {
  AuthRefreshNotifier(Stream<AuthViewState> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  StreamSubscription<AuthViewState>? _subscription;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final authRefreshNotifierProvider = ChangeNotifierProvider<AuthRefreshNotifier>(
  (ref) {
    final stream = ref.watch(authNotifierProvider.notifier).stateStream;
    return AuthRefreshNotifier(stream);
  },
);
