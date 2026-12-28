import 'package:supabase_flutter/supabase_flutter.dart';

/// The leagues with a star kept on the account of the signed-in user.
abstract class OwnLeaguesRepository {
  /// Null until the user chooses.
  Future<Set<int>?> fetch();

  Future<void> save(Set<int> leagueIds);
}

class SupabaseOwnLeaguesRepository implements OwnLeaguesRepository {
  const SupabaseOwnLeaguesRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  @override
  Future<Set<int>?> fetch() async {
    final row = await _client
        .from('profiles')
        .select('own_leagues')
        .eq('id', _userId)
        .single();
    return (row['own_leagues'] as List?)?.cast<int>().toSet();
  }

  @override
  Future<void> save(Set<int> leagueIds) => _client
      .from('profiles')
      .update({'own_leagues': leagueIds.toList()})
      .eq('id', _userId);
}
