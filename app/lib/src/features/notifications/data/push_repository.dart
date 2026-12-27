import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/browser/push_browser.dart';

/// The browsers of the signed-in user that get notifications.
abstract class PushRepository {
  /// Null while the feature is off on the server.
  Future<String?> fetchPublicKey();

  Future<void> save(BrowserSubscription subscription, {required String locale});

  /// Whether the server sends to this browser for the signed-in user. Also tells
  /// the language of the texts.
  Future<bool> check(String endpoint, {required String locale});

  Future<void> delete(String endpoint);
}

class SupabasePushRepository implements PushRepository {
  SupabasePushRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String?> fetchPublicKey() => _client.rpc<String?>('push_public_key');

  @override
  Future<void> save(
    BrowserSubscription subscription, {
    required String locale,
  }) => _client.rpc<void>(
    'save_push_subscription',
    params: {
      'p_endpoint': subscription.endpoint,
      'p_p256dh': subscription.p256dh,
      'p_auth': subscription.auth,
      'p_locale': locale,
    },
  );

  @override
  Future<bool> check(String endpoint, {required String locale}) =>
      _client.rpc<bool>(
        'check_push_subscription',
        params: {'p_endpoint': endpoint, 'p_locale': locale},
      );

  @override
  Future<void> delete(String endpoint) => _client.rpc<void>(
    'delete_push_subscription',
    params: {'p_endpoint': endpoint},
  );
}
