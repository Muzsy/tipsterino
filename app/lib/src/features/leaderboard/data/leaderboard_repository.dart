import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/leaderboard.dart';

abstract class LeaderboardRepository {
  Future<Leaderboard> fetch(LeaderboardQuery query);
}

class SupabaseLeaderboardRepository implements LeaderboardRepository {
  const SupabaseLeaderboardRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Leaderboard> fetch(LeaderboardQuery query) async =>
      Leaderboard.fromMap(
        await _client.rpc<Map<String, dynamic>>(
          'get_leaderboard',
          params: {'p_period': query.period.name, 'p_scope': query.scope.name},
        ),
      );
}
