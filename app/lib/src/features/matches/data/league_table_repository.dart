import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/league_table.dart';

abstract class LeagueTableRepository {
  /// Null when the league has no table, or tables are switched off.
  Future<LeagueTable?> fetch(int leagueId);
}

class SupabaseLeagueTableRepository implements LeagueTableRepository {
  const SupabaseLeagueTableRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<LeagueTable?> fetch(int leagueId) async {
    final answer = await _client.rpc<Map<String, dynamic>?>(
      'get_league_table',
      params: {'p_league_id': leagueId},
    );
    return answer == null ? null : LeagueTable.fromMap(answer);
  }
}
