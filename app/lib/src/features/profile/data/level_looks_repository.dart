import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/level_look.dart';

/// What the levels give and what the users wear of it.
abstract class LevelLooksRepository {
  /// By user id. Those are missing who have nothing or hide their level.
  Future<Map<String, LevelLook>> fetchLooks(List<String> userIds);

  /// Null while the feature is off on the server.
  Future<LevelRewards?> fetchRewards();

  Future<void> save(LookChoice choice);

  /// The most users in one [fetchLooks].
  static const maxUsers = 200;
}

class SupabaseLevelLooksRepository implements LevelLooksRepository {
  const SupabaseLevelLooksRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, LevelLook>> fetchLooks(List<String> userIds) async {
    final map = await _client.rpc<Map<String, dynamic>>(
      'get_looks',
      params: {'p_user_ids': userIds},
    );
    return {
      for (final MapEntry(:key, :value) in map.entries)
        key: LevelLook.fromMap(value as Map<String, dynamic>),
    };
  }

  @override
  Future<LevelRewards?> fetchRewards() async {
    final map = await _client.rpc<Map<String, dynamic>?>('get_level_rewards');
    return map == null ? null : LevelRewards.fromMap(map);
  }

  @override
  Future<void> save(LookChoice choice) => _client.rpc<void>(
    'set_look',
    params: {
      'p_frame': choice.frame.value,
      'p_title': choice.title.value,
      'p_color': choice.color?.name,
      'p_badges': [for (final badge in choice.badges) badge.value],
    },
  );
}
