import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/app_settings.dart';
import 'supabase_provider.dart';

/// Where the crests are, by the name of the club.
class ClubCrests {
  const ClubCrests({this.urls = const {}, this.headers = const {}});

  final Map<String, String> urls;

  /// To be sent with every image request.
  final Map<String, String> headers;
}

/// Empty while crests are switched off on the server, still loading, or failed:
/// the drawn team picture is shown then.
final clubCrestsProvider = FutureProvider<ClubCrests>((ref) async {
  final client = ref.watch(supabaseConfigProvider).client;
  final isEnabled = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['club_crests_enabled'] == 1,
    ),
  );
  if (client == null || !isEnabled) return const ClubCrests();
  try {
    final rows = await client.rpc<List<dynamic>>('list_club_crests');
    return ClubCrests(
      urls: {
        for (final row in rows.cast<Map<String, dynamic>>())
          row['name'] as String:
              '${client.rest.url}/rpc/club_crest'
              '?p_club_id=${row['club_id']}&p_version=${row['version']}',
      },
      headers: {
        'Accept': 'image/png',
        'apikey': ?client.rest.headers['apikey'],
      },
    );
  } catch (error) {
    debugPrint('Loading the club crests failed: $error');
    return const ClubCrests();
  }
});
