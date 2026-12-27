import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

import '../domain/machine_round.dart';

abstract class MachineRepository {
  /// The latest round. Null before the first one and while switched off.
  Future<MachineRound?> fetch();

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
  Future<bool> submitTips(String roundId, ChallengeTips tips) async {
    final answer = await _client
        .rpc<Map<String, dynamic>>(
          'submit_machine_tips',
          params: {
            'p_round_id': roundId,
            'p_tips': [
              for (final MapEntry(key: id, value: outcome) in tips.entries)
                {'fixture_id': id, 'outcome': outcome.name},
            ],
          },
        )
        .timeout(_timeout);
    return answer['status'] == 'saved';
  }
}
