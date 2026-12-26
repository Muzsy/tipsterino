import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_callback_provider.dart';

import '../support/memory_auth_storage.dart';

void main() {
  Future<AuthCallbackOutcome> open(String link) async {
    final client = SupabaseClient(
      'http://localhost',
      'key',
      httpClient: MockClient((_) async => fail('No request expected')),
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
    final result = await container.read(authCallbackHandlerProvider)(
      Uri.parse('https://tipsterino.hu/auth/callback$link'),
    );
    return result.outcome;
  }

  test('a link from another browser asks for signing in', () async {
    expect(await open('?code=abc'), AuthCallbackOutcome.signInNeeded);
  });

  test('the link of a repeated email asks for signing in', () async {
    expect(
      await open('#access_token=abc&type=signup'),
      AuthCallbackOutcome.signInNeeded,
    );
  });

  test('an error after the # counts as expired', () async {
    expect(
      await open(
        '#error=access_denied&error_code=otp_expired'
        '&error_description=Email+link+is+invalid+or+has+expired',
      ),
      AuthCallbackOutcome.expired,
    );
  });

  test('an address without anything in it is an error', () async {
    expect(await open(''), AuthCallbackOutcome.error);
  });
}
