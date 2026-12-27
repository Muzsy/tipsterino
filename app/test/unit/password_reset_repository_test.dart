import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/auth/data/password_reset_repository.dart';

import '../support/memory_auth_storage.dart';

void main() {
  SupabasePasswordResetRepository repository(
    Future<http.Response> Function(http.Request) answer,
  ) {
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient(answer),
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: MemoryAuthStorage(),
      ),
    );
    addTearDown(client.dispose);
    return SupabasePasswordResetRepository(client.auth);
  }

  http.Response error(int status, String code) => http.Response(
    jsonEncode({'code': code, 'message': code}),
    status,
    headers: {'x-supabase-api-version': '2024-01-01'},
  );

  Matcher failsWith(PasswordResetFailure failure) => throwsA(
    isA<PasswordResetException>().having((e) => e.failure, 'failure', failure),
  );

  test('the email limit does not reveal that the account exists', () async {
    final limited = repository(
      (_) async => error(429, 'over_email_send_rate_limit'),
    );
    await limited.requestLink('me@example.com');

    final busy = repository(
      (_) async => error(429, 'over_request_rate_limit'),
    );
    await expectLater(
      busy.requestLink('me@example.com'),
      failsWith(PasswordResetFailure.tooManyRequests),
    );
  });

  test('the request names the address of the reset screen', () async {
    late Uri requested;
    await repository((request) async {
      requested = request.url;
      return http.Response('{}', 200);
    }).requestLink('me@example.com');
    expect(requested.queryParameters['redirect_to'], passwordResetRedirectUri);
  });

  test('the link of the website needs nothing stored in the browser', () async {
    late http.Request sent;
    await expectLater(
      repository((request) async {
        sent = request;
        return error(403, 'otp_expired');
      }).openLink(
        Uri.parse('https://tipsterino.hu/auth/callback/reset?token_hash=abc'),
      ),
      failsWith(PasswordResetFailure.linkExpired),
    );
    expect(sent.url.path, endsWith('/verify'));
    expect(
      jsonDecode(sent.body),
      allOf(containsPair('type', 'recovery'), containsPair('token_hash', 'abc')),
    );
  });

  test('a link with an error or from another phone counts as expired', () async {
    final untouched = repository((_) async => fail('No request expected'));
    for (final query in [
      'error=access_denied&error_code=otp_expired&error_description=expired',
      'code=requested-on-another-phone',
    ]) {
      await expectLater(
        untouched.openLink(Uri.parse('$passwordResetRedirectUri?$query')),
        failsWith(PasswordResetFailure.linkExpired),
      );
    }
  });
}
