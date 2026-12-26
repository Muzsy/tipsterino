import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match_card.dart';

abstract class MatchFeedRepository {
  Future<List<FeedCard>> fetchAll();

  /// Null takes the reaction back. False when the tip cannot be seen any more.
  Future<bool> react({
    required int fixtureId,
    required String friendId,
    required TipReaction? reaction,
  });

  /// Whether friends see the user's tips after the kickoff.
  Future<bool> fetchTipsShared();

  Future<void> setTipsShared({required bool isShared});
}

class SupabaseMatchFeedRepository implements MatchFeedRepository {
  const SupabaseMatchFeedRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<List<FeedCard>> fetchAll() async {
    final rows = await _client.rpc<List<dynamic>>('get_match_feed');
    return [
      for (final row in rows) FeedCard.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<bool> react({
    required int fixtureId,
    required String friendId,
    required TipReaction? reaction,
  }) => _client
      .rpc<bool>(
        'react_to_tip',
        params: {
          'p_fixture_id': fixtureId,
          'p_tipper_id': friendId,
          'p_reaction': reaction?.name,
        },
      )
      .timeout(_timeout);

  @override
  Future<bool> fetchTipsShared() => _client.rpc<bool>('get_tips_shared');

  @override
  Future<void> setTipsShared({required bool isShared}) => _client
      .rpc<void>('set_tips_shared', params: {'p_shared': isShared})
      .timeout(_timeout);
}
