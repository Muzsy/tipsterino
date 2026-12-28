import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

/// Adjustable amounts and limits, as the server sends them.
///
/// The server enforces every limit again; these values are for display and for
/// early checks. Do not add fallback numbers in the app: a missing value means
/// it is unknown.
class AppSettings {
  const AppSettings(this._values);

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings({
      for (final entry in json.entries)
        if (entry.value case final num value) entry.key: value.toInt(),
    });
  }

  final Map<String, int> _values;

  /// Value of a key from `public.get_app_settings()`, for example `stake_max`.
  int? operator [](String key) => _values[key];

  int? get dailyBonusAmount => _values['daily_bonus_amount'];
}

/// Changes only when another user signs in or out, not with every new token.
final _signedInUserIdProvider = StreamProvider.autoDispose<String?>((ref) {
  final auth = ref.watch(supabaseConfigProvider).client?.auth;
  if (auth == null) return Stream.value(null);
  return auth.onAuthStateChange
      .map((change) => change.session?.user.id)
      .distinct();
});

/// Null when Supabase is not configured. Depends on the user too, because a
/// switch can be on for the testers only.
final appSettingsProvider = FutureProvider.autoDispose<AppSettings?>((
  ref,
) async {
  final client = ref.watch(supabaseConfigProvider).client;
  if (client == null) {
    return null;
  }
  ref.watch(
    _signedInUserIdProvider.select(
      (user) => user.hasValue ? user.value : client.auth.currentUser?.id,
    ),
  );
  final response = await client.rpc<Map<String, dynamic>>('get_app_settings');
  return AppSettings.fromJson(response);
});
