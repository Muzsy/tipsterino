import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../data/password_reset_repository.dart';
import 'state/auth_provider.dart';

extension AuthErrorText on AppLocalizations {
  String signInError(SignInFailure failure) => switch (failure) {
    SignInFailure.invalidCredentials => auth_error_invalid_credentials,
    SignInFailure.emailNotConfirmed => auth_error_email_not_confirmed,
    SignInFailure.tooManyRequests => auth_error_try_later,
    SignInFailure.suspended => auth_error_suspended,
    SignInFailure.connection => auth_error_connection,
    SignInFailure.other => authGenericError,
  };

  String confirmationResendError(Object error) => switch (error) {
    AuthRetryableFetchException() => auth_error_connection,
    AuthException(code: 'over_request_rate_limit') => auth_error_try_later,
    _ => unknown_error_try_again,
  };

  String passwordResetError(Object error) => switch (error) {
    PasswordResetException(:final failure) => switch (failure) {
      PasswordResetFailure.linkExpired => auth_reset_password_link_expired,
      PasswordResetFailure.samePassword => auth_reset_password_same,
      PasswordResetFailure.weakPassword => auth_reset_password_weak,
      PasswordResetFailure.tooManyRequests => auth_error_try_later,
      PasswordResetFailure.connection => auth_error_connection,
      PasswordResetFailure.other => unknown_error_try_again,
    },
    _ => unknown_error_try_again,
  };
}
