import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

const _dsn = String.fromEnvironment('SENTRY_DSN');
const _environment = String.fromEnvironment(
  'APP_ENV',
  defaultValue: 'development',
);

/// Sends uncaught errors to Sentry. Without a SENTRY_DSN dart-define nothing is
/// started and nothing leaves the device.
Future<void> startErrorReporting() async {
  if (_dsn.isEmpty) return;
  try {
    await SentryFlutter.init((options) {
      options
        ..dsn = _dsn
        ..environment = _environment
        // Log lines can hold personal data.
        ..enablePrintBreadcrumbs = false
        // In a browser this would load a script from the servers of Sentry.
        ..autoInitializeNativeSdk = !kIsWeb
        ..beforeSend = (event, hint) => prepareErrorEvent(event);
    });
  } catch (error) {
    debugPrint('Starting the error reporting failed: $error');
  }
}

/// Null for errors that are part of normal use. Everything else goes without
/// data about the user.
@visibleForTesting
SentryEvent? prepareErrorEvent(SentryEvent event) {
  final error = event.throwable;
  if (error is Object && isExpectedError(error)) return null;
  return event..user = null;
}

/// Whether the error only says that the phone was offline, or that a link from
/// an email was expired.
bool isExpectedError(Object error) =>
    error is SocketException ||
    error is TimeoutException ||
    error is AuthRetryableFetchException ||
    // By name, because package:http is not a direct dependency.
    error.toString().startsWith('ClientException') ||
    isExpiredLinkError(error);

/// A used or expired link from an email. Its screen tells the user.
bool isExpiredLinkError(Object error) {
  if (error is! AuthException) return false;
  final message = error.message.toLowerCase();
  return message.contains('expired') ||
      message.contains('invalid') ||
      message.contains('access_denied') ||
      error.code?.toLowerCase() == 'access_denied' ||
      error.statusCode == '403';
}

/// Reports errors that a provider turned into an error state. The screens show
/// them, so without this nobody else would hear about them.
class ErrorReportingObserver extends ProviderObserver {
  const ErrorReportingObserver();

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    if (Sentry.isEnabled) {
      unawaited(Sentry.captureException(error, stackTrace: stackTrace));
    }
  }
}
