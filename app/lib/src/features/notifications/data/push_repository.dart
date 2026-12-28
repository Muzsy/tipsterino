import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/browser/push_browser.dart';

/// Which notifications about the own game the user asked for.
typedef PushPreferences = ({bool tickets, bool reminders});

/// The browsers of the signed-in user that get notifications.
abstract class PushRepository {
  /// Null while the feature is off on the server.
  Future<String?> fetchPublicKey();

  Future<void> save(BrowserSubscription subscription, {required String locale});

  /// Tells the server that this browser is still in use, and the language of the
  /// texts. False if the server sends to it for another user.
  Future<bool> confirm(
    BrowserSubscription subscription, {
    required String locale,
  });

  Future<void> delete(String endpoint);

  /// Null while the feature is off on the server.
  Future<PushPreferences?> fetchPreferences();

  /// Null leaves a choice as it is.
  Future<void> setPreferences({bool? tickets, bool? reminders});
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
    params: _params(subscription, locale),
  );

  static Map<String, String> _params(
    BrowserSubscription subscription,
    String locale,
  ) => {
    'p_endpoint': subscription.endpoint,
    'p_p256dh': subscription.p256dh,
    'p_auth': subscription.auth,
    'p_locale': locale,
  };

  @override
  Future<bool> confirm(
    BrowserSubscription subscription, {
    required String locale,
  }) => _client.rpc<bool>(
    'confirm_push_subscription',
    params: _params(subscription, locale),
  );

  @override
  Future<void> delete(String endpoint) => _client.rpc<void>(
    'delete_push_subscription',
    params: {'p_endpoint': endpoint},
  );

  @override
  Future<PushPreferences?> fetchPreferences() async {
    final map = await _client.rpc<Map<String, dynamic>?>(
      'get_push_preferences',
    );
    if (map == null) return null;
    return (
      tickets: map['tickets'] as bool,
      reminders: map['reminders'] as bool,
    );
  }

  @override
  Future<void> setPreferences({bool? tickets, bool? reminders}) =>
      _client.rpc<void>(
        'set_push_preferences',
        params: {'p_tickets': tickets, 'p_reminders': reminders},
      );
}
