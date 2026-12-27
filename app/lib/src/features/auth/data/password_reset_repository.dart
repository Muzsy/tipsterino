import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/navigation/auth_redirect.dart';

/// Address in the reset email.
String get passwordResetRedirectUri => authRedirectUri('/auth/callback/reset');

enum PasswordResetFailure {
  /// The link expired or was used already. A link requested in the Android app
  /// ends here on other devices too.
  linkExpired,
  samePassword,
  weakPassword,
  tooManyRequests,
  connection,
  other,
}

class PasswordResetException implements Exception {
  const PasswordResetException(this.failure);

  final PasswordResetFailure failure;

  @override
  String toString() => 'PasswordResetException(${failure.name})';
}

/// Every method throws [PasswordResetException] when it fails.
abstract class PasswordResetRepository {
  /// Succeeds for unknown addresses too.
  Future<void> requestLink(String email);

  /// Exchanges the link of the email for a session, which signs the user in.
  ///
  /// A link requested on the website has a `token_hash` and works in any browser.
  /// One requested in the app has a `code`, which works only on that device.
  Future<void> openLink(Uri link);

  /// Needs the session created by [openLink].
  Future<void> setPassword(String password);
}

class SupabasePasswordResetRepository implements PasswordResetRepository {
  const SupabasePasswordResetRepository(this._auth);

  final GoTrueClient _auth;

  @override
  Future<void> requestLink(String email) => _guard(() async {
    try {
      await _auth.resetPasswordForEmail(
        email,
        redirectTo: passwordResetRedirectUri,
      );
    } on AuthException catch (error) {
      // Only an existing address can run into this limit, so reporting it would
      // reveal that the account exists.
      if (error.code != 'over_email_send_rate_limit') rethrow;
    }
  });

  @override
  Future<void> openLink(Uri link) => _guard(
    () => switch (link.queryParameters['token_hash']) {
      final tokenHash? => _auth.verifyOTP(
        type: OtpType.recovery,
        tokenHash: tokenHash,
      ),
      null => _auth.getSessionFromUrl(link),
    },
    // Missing code or verifier, expired or used token: a new link solves all.
    fallback: PasswordResetFailure.linkExpired,
  );

  @override
  Future<void> setPassword(String password) =>
      _guard(() => _auth.updateUser(UserAttributes(password: password)));

  Future<void> _guard(
    Future<void> Function() action, {
    PasswordResetFailure fallback = PasswordResetFailure.other,
  }) async {
    try {
      await action();
    } on AuthRetryableFetchException {
      throw const PasswordResetException(PasswordResetFailure.connection);
    } on AuthSessionMissingException {
      throw const PasswordResetException(PasswordResetFailure.linkExpired);
    } on AuthException catch (error) {
      throw PasswordResetException(switch (error.code) {
        'same_password' => PasswordResetFailure.samePassword,
        'weak_password' => PasswordResetFailure.weakPassword,
        'over_request_rate_limit' => PasswordResetFailure.tooManyRequests,
        _ => fallback,
      });
    }
  }
}
