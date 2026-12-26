import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

const _overrideUrl = String.fromEnvironment('IT_SUPABASE_URL');
const _overrideAnonKey = String.fromEnvironment('IT_SUPABASE_ANON_KEY');
const _defaultUrl = String.fromEnvironment('SUPABASE_URL');
const _defaultAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Creates a client for tests tagged `live-supabase`.
///
/// Built without `Supabase.initialize`, which needs platform plugins, and
/// without a test binding, which answers every HTTP request with status 400.
/// Each call returns an independent client, so several users can be signed in
/// at the same time.
///
/// With [storage] it signs in from email links the way the app does (PKCE).
SupabaseClient createLiveSupabaseClient({GotrueAsyncStorage? storage}) {
  final url = _overrideUrl.isNotEmpty ? _overrideUrl : _defaultUrl;
  final anonKey = _overrideAnonKey.isNotEmpty
      ? _overrideAnonKey
      : _defaultAnonKey;

  if (url.isEmpty || anonKey.isEmpty) {
    fail(
      'Missing SUPABASE_URL/SUPABASE_ANON_KEY dart-defines. '
      'You can also pass IT_SUPABASE_URL/IT_SUPABASE_ANON_KEY overrides.',
    );
  }

  return SupabaseClient(
    url,
    anonKey,
    authOptions: AuthClientOptions(
      autoRefreshToken: false,
      authFlowType: storage == null ? AuthFlowType.implicit : AuthFlowType.pkce,
      pkceAsyncStorage: storage,
    ),
  );
}

/// A freshly registered user with its own signed-in client.
class LiveUser {
  LiveUser._(this.client, this.id);

  final SupabaseClient client;
  final String id;

  SupabaseConfiguration get config =>
      SupabaseConfiguration(isConfigured: true, client: client);

  /// Registers a user. [nickname] must be unique and match the profile rules
  /// (3-20 characters: a-z, 0-9, `_`, `.`).
  static Future<LiveUser> register(
    String nickname, {
    String? inviteCode,
  }) async {
    final client = createLiveSupabaseClient();
    final response = await client.auth.signUp(
      email: '$nickname@example.com',
      password: 'ValidP@ss1',
      data: {
        'nickname': nickname,
        'avatar_key': 'default',
        'consents': ['adult', 'terms', 'privacy'],
        'invite_code': ?inviteCode,
      },
    );
    expect(
      response.session,
      isNotNull,
      reason: 'The stack must have email confirmation turned off.',
    );
    return LiveUser._(client, response.user!.id);
  }
}
