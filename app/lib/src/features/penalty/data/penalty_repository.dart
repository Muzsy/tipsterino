import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/penalty_duel.dart';

abstract class PenaltyRepository {
  /// The open duels, and the results of the last two days.
  Future<List<PenaltyDuel>> fetchAll();

  /// Null for one that does not exist any more.
  Future<PenaltyDuel?> fetch(String duelId);

  Future<PenaltyOpponents> fetchOpponents();

  /// Against the machine without a [friendId]. With [shots] and [dives] it is sent
  /// to a friend, otherwise it is live. Repeating the call with the same [requestId]
  /// is safe.
  Future<PenaltyAnswer> start({
    required String requestId,
    String? friendId,
    List<PenaltyDirection>? shots,
    List<PenaltyDirection>? dives,
  });

  /// Accepts or declines an invitation, or calls off the user's own.
  Future<PenaltyAnswer> answer(String duelId, {required bool isAccepted});

  /// Tells the keeper of a live duel something before the shot.
  Future<void> hint(String duelId, int turn, PenaltyDirection direction);

  /// Where the user shoots or dives. Repeating it changes nothing.
  Future<PenaltyAnswer> choose(
    String duelId,
    int turn,
    PenaltyDirection direction, {
    PenaltyDirection? hint,
  });

  /// Tells the server that the user has the app open.
  Future<void> reportPresence();
}

class SupabasePenaltyRepository implements PenaltyRepository {
  const SupabasePenaltyRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  Future<PenaltyAnswer> _ask(String name, Map<String, Object?> params) async =>
      PenaltyAnswer.fromMap(
        await _client
            .rpc<Map<String, dynamic>>(name, params: params)
            .timeout(_timeout),
      );

  @override
  Future<List<PenaltyDuel>> fetchAll() async {
    final rows = await _client
        .rpc<List<dynamic>>('get_penalty_duels')
        .timeout(_timeout);
    return [
      for (final row in rows) PenaltyDuel.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<PenaltyDuel?> fetch(String duelId) async {
    final row = await _client
        .rpc<Map<String, dynamic>?>(
          'get_penalty_duel',
          params: {'p_duel_id': duelId},
        )
        .timeout(_timeout);
    return row == null ? null : PenaltyDuel.fromMap(row);
  }

  @override
  Future<PenaltyOpponents> fetchOpponents() async => PenaltyOpponents.fromMap(
    await _client
        .rpc<Map<String, dynamic>>('get_penalty_opponents')
        .timeout(_timeout),
  );

  @override
  Future<PenaltyAnswer> start({
    required String requestId,
    String? friendId,
    List<PenaltyDirection>? shots,
    List<PenaltyDirection>? dives,
  }) => _ask('start_penalty_duel', {
    'p_request_id': requestId,
    'p_friend_id': friendId,
    'p_is_live': friendId != null && shots == null,
    'p_shots': shots == null ? null : [for (final shot in shots) shot.name],
    'p_dives': dives == null ? null : [for (final dive in dives) dive.name],
  });

  @override
  Future<PenaltyAnswer> answer(String duelId, {required bool isAccepted}) =>
      _ask('answer_penalty_duel', {
        'p_duel_id': duelId,
        'p_accept': isAccepted,
      });

  @override
  Future<void> hint(String duelId, int turn, PenaltyDirection direction) =>
      _client
          .rpc<void>(
            'hint_penalty',
            params: {
              'p_duel_id': duelId,
              'p_turn': turn,
              'p_direction': direction.name,
            },
          )
          .timeout(_timeout);

  @override
  Future<PenaltyAnswer> choose(
    String duelId,
    int turn,
    PenaltyDirection direction, {
    PenaltyDirection? hint,
  }) => _ask('choose_penalty', {
    'p_duel_id': duelId,
    'p_turn': turn,
    'p_direction': direction.name,
    'p_hint': hint?.name,
  });

  @override
  Future<void> reportPresence() =>
      _client.rpc<void>('report_presence').timeout(_timeout);
}
