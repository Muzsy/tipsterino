import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/more_less_game.dart';

abstract class MoreLessRepository {
  /// The open games, and the results of the last two days.
  Future<List<MoreLessGame>> fetchAll();

  /// Null for one that does not exist any more.
  Future<MoreLessGame?> fetch(String gameId);

  Future<MoreLessOptions> fetchOptions();

  /// Against the machine without [friendIds], about any league without a [leagueId].
  /// Repeating the call with the same [requestId] is safe.
  Future<MoreLessReply> start({
    required String requestId,
    List<String> friendIds = const [],
    int? leagueId,
  });

  /// Accepts or declines an invitation; the creator starts the game without waiting
  /// any longer, or calls it off.
  Future<MoreLessReply> answer(String gameId, {required bool isAccepted});

  /// Asks for the next question of a user who plays alone.
  Future<MoreLessReply> goOn(String gameId);

  /// Repeating it changes nothing.
  Future<MoreLessReply> choose(
    String gameId,
    int turn,
    MoreLessChoice choice, {
    required bool isCaptain,
  });
}

class SupabaseMoreLessRepository implements MoreLessRepository {
  const SupabaseMoreLessRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  Future<MoreLessReply> _ask(String name, Map<String, Object?> params) async =>
      MoreLessReply.fromMap(
        await _client
            .rpc<Map<String, dynamic>>(name, params: params)
            .timeout(_timeout),
      );

  @override
  Future<List<MoreLessGame>> fetchAll() async {
    final rows = await _client
        .rpc<List<dynamic>>('get_more_less_games')
        .timeout(_timeout);
    return [
      for (final row in rows) MoreLessGame.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<MoreLessGame?> fetch(String gameId) async {
    final row = await _client
        .rpc<Map<String, dynamic>?>(
          'get_more_less_game',
          params: {'p_game_id': gameId},
        )
        .timeout(_timeout);
    return row == null ? null : MoreLessGame.fromMap(row);
  }

  @override
  Future<MoreLessOptions> fetchOptions() async => MoreLessOptions.fromMap(
    await _client
        .rpc<Map<String, dynamic>>('get_more_less_options')
        .timeout(_timeout),
  );

  @override
  Future<MoreLessReply> start({
    required String requestId,
    List<String> friendIds = const [],
    int? leagueId,
  }) => _ask('start_more_less_game', {
    'p_request_id': requestId,
    'p_friend_ids': friendIds,
    'p_league_id': leagueId,
  });

  @override
  Future<MoreLessReply> answer(String gameId, {required bool isAccepted}) =>
      _ask('answer_more_less_invitation', {
        'p_game_id': gameId,
        'p_accept': isAccepted,
      });

  @override
  Future<MoreLessReply> goOn(String gameId) =>
      _ask('continue_more_less_game', {'p_game_id': gameId});

  @override
  Future<MoreLessReply> choose(
    String gameId,
    int turn,
    MoreLessChoice choice, {
    required bool isCaptain,
  }) => _ask('answer_more_less_question', {
    'p_game_id': gameId,
    'p_turn': turn,
    'p_answer': choice.name,
    'p_is_captain': isCaptain,
  });
}
