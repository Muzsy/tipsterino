import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/data/password_reset_repository.dart';

import '../support/memory_auth_storage.dart';

String _token() {
  String part(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final expiry = DateTime.now().add(const Duration(hours: 1));
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': 'me', 'exp': expiry.millisecondsSinceEpoch ~/ 1000})}.'
      'signature';
}

void main() {
  test('the live connection follows a sign-in with a reset link', () async {
    final token = _token();
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient(
        (request) async => request.url.path.endsWith('/verify')
            ? http.Response(
                jsonEncode({
                  'access_token': token,
                  'refresh_token': 'refresh',
                  'token_type': 'bearer',
                  'expires_in': 3600,
                  'user': {
                    'id': 'me',
                    'aud': 'authenticated',
                    'app_metadata': <String, dynamic>{},
                    'user_metadata': <String, dynamic>{},
                    'created_at': '2030-01-01T00:00:00Z',
                  },
                }),
                200,
              )
            : http.Response('{}', 404),
      ),
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: MemoryAuthStorage(),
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
    // When the user appears, the subscriptions that depend on it start.
    final tokensAtSignIn = <String?>[];
    container.listen(currentUserIdProvider, (_, userId) {
      if (userId != null) tokensAtSignIn.add(client.realtime.accessToken);
    });

    await SupabasePasswordResetRepository(client.auth).openLink(
      Uri.parse('https://tipsterino.hu/auth/callback/reset?token_hash=abc'),
    );
    await pumpEventQueue();
    expect(tokensAtSignIn, [token]);
  });
}
