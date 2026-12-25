import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, PostgrestException;

import 'package:tipsterino/src/core/errors/error_reporting.dart';

void main() {
  SentryEvent? prepare(Object error) => prepareErrorEvent(
    SentryEvent(
      throwable: error,
      user: SentryUser(id: 'user', email: 'me@example.com'),
    ),
  );

  test('being offline and expired links are not reported', () {
    for (final error in [
      const SocketException('offline'),
      TimeoutException('slow'),
      ClientException('Connection closed'),
      const AuthException('Email link is invalid or has expired'),
    ]) {
      expect(prepare(error), isNull, reason: '$error');
    }
  });

  test('other errors are reported without the user', () {
    for (final error in [
      StateError('bug'),
      const PostgrestException(message: 'permission denied', code: '42501'),
    ]) {
      final event = prepare(error);
      expect(event?.throwable, error);
      expect(event?.user, isNull);
    }
  });

  test('nothing is started without an address', () async {
    await startErrorReporting();
    expect(Sentry.isEnabled, isFalse);
  });
}
