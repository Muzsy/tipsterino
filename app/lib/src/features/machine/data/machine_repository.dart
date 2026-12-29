import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

import '../domain/machine_round.dart';

abstract class MachineRepository {
  /// The latest round of the week. Null before the first one and while switched off.
  Future<MachineRound?> fetch();

  /// The games on matches the user chose: running ones, then the last ones over.
  Future<List<MachineRound>> fetchGames();

  /// Repeating the call with the same [requestId] is safe: it gives the game
  /// the first one started.
  Future<MachineGameAnswer> startGame({
    required String requestId,
    required ChallengeTips tips,
  });

  /// Whether the tips were saved. Not after the round closed.
  Future<bool> submitTips(String roundId, ChallengeTips tips);
}

class SupabaseMachineRepository implements MachineRepository {
  const SupabaseMachineRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<MachineRound?> fetch() async {
    final row = await _client
        .rpc<Map<String, dynamic>?>('get_machine_round')
        .timeout(_timeout);
    return row == null ? null : MachineRound.fromMap(row);
  }

  @override
  Future<List<MachineRound>> fetchGames() async {
    final rows = await _client
        .rpc<List<dynamic>>('get_machine_games')
        .timeout(_timeout);
    return [
      for (final row in rows) MachineRound.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<MachineGameAnswer> startGame({
    required String requestId,
    required ChallengeTips tips,
  }) async {
    final answer = await _client
        .rpc<Map<String, dynamic>>(
          'start_machine_game',
          params: {'p_request_id': requestId, 'p_tips': _tipsToJson(tips)},
        )
        .timeout(_timeout);
    return MachineGameAnswer.fromMap(answer);
  }

  @override
  Future<bool> submitTips(String roundId, ChallengeTips tips) async {
    final answer = await _client
        .rpc<Map<String, dynamic>>(
          'submit_machine_tips',
          params: {'p_round_id': roundId, 'p_tips': _tipsToJson(tips)},
        )
        .timeout(_timeout);
    return answer['status'] == 'saved';
  }

  static List<Map<String, Object>> _tipsToJson(ChallengeTips tips) => [
    for (final MapEntry(key: id, value: outcome) in tips.entries)
      {'fixture_id': id, 'outcome': outcome.name},
  ];
}
