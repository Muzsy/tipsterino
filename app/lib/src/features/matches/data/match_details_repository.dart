import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match_details.dart';

abstract class MatchDetailsRepository {
  /// Null when there is no such match, or match pages are switched off.
  Future<MatchDetails?> fetch(int fixtureId);
}

class SupabaseMatchDetailsRepository implements MatchDetailsRepository {
  const SupabaseMatchDetailsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<MatchDetails?> fetch(int fixtureId) async {
    final answer = await _client.rpc<Map<String, dynamic>?>(
      'get_match',
      params: {'p_fixture_id': fixtureId},
    );
    return answer == null ? null : MatchDetails.fromMap(answer);
  }
}
