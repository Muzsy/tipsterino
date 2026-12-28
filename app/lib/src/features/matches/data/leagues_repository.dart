import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/league.dart';

abstract class LeaguesRepository {
  /// Every offered league, also those without a match in the coming days.
  Future<List<League>> fetchAll();
}

class SupabaseLeaguesRepository implements LeaguesRepository {
  const SupabaseLeaguesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<League>> fetchAll() async {
    final rows = await _client.rpc<List<dynamic>>('list_leagues');
    return [
      for (final row in rows) League.fromMap(row as Map<String, dynamic>),
    ];
  }
}
