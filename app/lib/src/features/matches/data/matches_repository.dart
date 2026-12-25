import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match.dart';

abstract class MatchesRepository {
  /// Not started matches of the next 7 days.
  Future<List<Match>> fetchUpcoming();
}

class SupabaseMatchesRepository implements MatchesRepository {
  const SupabaseMatchesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Match>> fetchUpcoming() async {
    final rows = await _client.rpc<List<dynamic>>('list_upcoming_fixtures');
    return [
      for (final row in rows) Match.fromMap(row as Map<String, dynamic>),
    ];
  }
}
