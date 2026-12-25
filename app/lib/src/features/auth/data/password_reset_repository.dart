import 'package:supabase_flutter/supabase_flutter.dart';

/// Address in the reset email. It must be on the redirect list of the Supabase
/// project, and it must match the intent filter in AndroidManifest.xml.
const passwordResetRedirectUri =
    'io.tipsterino://auth-callback/auth/callback/reset';

enum PasswordResetFailure {
  /// The link expired, was used already or was requested on another device.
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
    () => _auth.getSessionFromUrl(link),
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
