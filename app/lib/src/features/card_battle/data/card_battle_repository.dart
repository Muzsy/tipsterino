import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/card_battle.dart';

abstract class CardBattleRepository {
  /// The open games, and the results of the last two days.
  Future<List<CardBattle>> fetchAll();

  /// Null for one that does not exist any more.
  Future<CardBattle?> fetch(String battleId);

  Future<CardBattleOptions> fetchOptions();

  /// Against the machine without a [friendId], with the clubs of any league without a
  /// [leagueId]. The other one begins a rematch. Repeating the call with the same
  /// [requestId] is safe.
  Future<CardBattleReply> start({
    required String requestId,
    String? friendId,
    int? leagueId,
    String? rematchOf,
  });

  /// Accepts or declines an invitation; the creator stops waiting and begins alone, or
  /// calls it off.
  Future<CardBattleReply> answer(String battleId, {required bool isAccepted});

  /// Lays a card, with a [topic] when the user has to say it. Repeating it changes
  /// nothing.
  Future<CardBattleReply> play(
    String battleId,
    int round,
    int number,
    CardTopic? topic,
  );
}

class SupabaseCardBattleRepository implements CardBattleRepository {
  const SupabaseCardBattleRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  Future<CardBattleReply> _ask(
    String name,
    Map<String, Object?> params,
  ) async => CardBattleReply.fromMap(
    await _client
        .rpc<Map<String, dynamic>>(name, params: params)
        .timeout(_timeout),
  );

  @override
  Future<List<CardBattle>> fetchAll() async {
    final rows = await _client
        .rpc<List<dynamic>>('get_card_battles')
        .timeout(_timeout);
    return [
      for (final row in rows) CardBattle.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<CardBattle?> fetch(String battleId) async {
    final row = await _client
        .rpc<Map<String, dynamic>?>(
          'get_card_battle',
          params: {'p_battle_id': battleId},
        )
        .timeout(_timeout);
    return row == null ? null : CardBattle.fromMap(row);
  }

  @override
  Future<CardBattleOptions> fetchOptions() async => CardBattleOptions.fromMap(
    await _client
        .rpc<Map<String, dynamic>>('get_card_battle_options')
        .timeout(_timeout),
  );

  @override
  Future<CardBattleReply> start({
    required String requestId,
    String? friendId,
    int? leagueId,
    String? rematchOf,
  }) => _ask('start_card_battle', {
    'p_request_id': requestId,
    'p_friend_id': friendId,
    'p_league_id': leagueId,
    'p_rematch_of': rematchOf,
  });

  @override
  Future<CardBattleReply> answer(String battleId, {required bool isAccepted}) =>
      _ask('answer_card_battle', {
        'p_battle_id': battleId,
        'p_accept': isAccepted,
      });

  @override
  Future<CardBattleReply> play(
    String battleId,
    int round,
    int number,
    CardTopic? topic,
  ) => _ask('play_battle_card', {
    'p_battle_id': battleId,
    'p_round': round,
    'p_number': number,
    'p_topic': topic?.name,
  });
}
