import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_callback_provider.dart';

import '../support/memory_auth_storage.dart';

void main() {
  Future<AuthCallbackStatus> open(
    String link, {
    Future<http.Response> Function(http.Request)? answer,
    String? verifier,
  }) async {
    final storage = MemoryAuthStorage();
    if (verifier != null) {
      await storage.setItem(
        key: 'supabase.auth.token-code-verifier',
        value: verifier,
      );
    }
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient(
        answer ?? (_) async => fail('No request expected'),
      ),
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: storage,
      ),
    );
    addTearDown(client.dispose);
    final container = ProviderContainer(
      overrides: [
        supabaseConfigProvider.overrideWithValue(
          SupabaseConfiguration(isConfigured: true, client: client),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container.read(authCallbackHandlerProvider)(
      Uri.parse('https://tipsterino.hu/auth/callback$link'),
    );
  }

  http.Response error(int status, String code) => http.Response(
    jsonEncode({'code': code, 'message': code}),
    status,
    headers: {'x-supabase-api-version': '2024-01-01'},
  );

  test('the link of the website needs nothing stored in the browser', () async {
    late http.Request sent;
    expect(
      await open(
        '?token_hash=abc',
        answer: (request) async {
          sent = request;
          return error(403, 'otp_expired');
        },
      ),
      AuthCallbackStatus.expired,
    );
    expect(sent.url.path, endsWith('/verify'));
    expect(
      jsonDecode(sent.body),
      allOf(containsPair('type', 'signup'), containsPair('token_hash', 'abc')),
    );
  });

  test('a busy server can be asked again', () async {
    expect(
      await open(
        '?token_hash=abc',
        answer: (_) async => error(429, 'over_request_rate_limit'),
      ),
      AuthCallbackStatus.tooManyRequests,
    );
    expect(
      await open(
        '?token_hash=abc',
        answer: (_) async => throw http.ClientException('offline'),
      ),
      AuthCallbackStatus.connection,
    );
  });

  test(
    'a code of another registration in this browser asks for signing in',
    () async {
      expect(
        await open(
          '?code=abc',
          verifier: 'of-another-registration',
          answer: (_) async => error(400, 'bad_code_verifier'),
        ),
        AuthCallbackStatus.signInNeeded,
      );
    },
  );

  test('a link from another browser asks for signing in', () async {
    expect(await open('?code=abc'), AuthCallbackStatus.signInNeeded);
  });

  test('the link of a repeated email asks for signing in', () async {
    expect(
      await open('#access_token=abc&type=signup'),
      AuthCallbackStatus.signInNeeded,
    );
  });

  test('an error after the # counts as expired', () async {
    expect(
      await open(
        '#error=access_denied&error_code=otp_expired'
        '&error_description=Email+link+is+invalid+or+has+expired',
      ),
      AuthCallbackStatus.expired,
    );
  });

  test('an address without anything in it is an error', () async {
    expect(await open(''), AuthCallbackStatus.error);
  });
}
