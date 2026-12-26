import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

import '../domain/team.dart';
import '../domain/team_match.dart';

/// See docs/core_logic/teams.md. Refusals are the codes of the server.
abstract class TeamsRepository {
  /// Null without a team.
  Future<Team?> fetchTeam();

  /// The latest weekly match. Null without a team or a match.
  Future<TeamMatch?> fetchMatch();

  /// Null when the team was created, otherwise why not.
  Future<String?> create(String name);

  /// `joined`, `member`, `in_team`, `full`, `invalid` or `rate_limited`.
  Future<String> join(String code);

  Future<void> leave();

  /// The user's own code to invite into the team.
  Future<String> fetchInviteCode();

  /// Null when the tips were saved, otherwise why not.
  Future<String?> submitTips(String roundId, ChallengeTips tips);

  // The rights of the captain. Each returns whether it was done.
  Future<bool> rename(String name);
  Future<bool> remove(String memberId);
  Future<bool> handOver(String memberId);

  /// No invite of the team that was sent so far works afterwards.
  Future<bool> resetInvites();
}

class SupabaseTeamsRepository implements TeamsRepository {
  const SupabaseTeamsRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  Future<T> _call<T>(String function, [Map<String, dynamic>? params]) =>
      _client.rpc<T>(function, params: params).timeout(_timeout);

  Future<String?> _refusal(
    String function,
    Map<String, dynamic> params,
  ) async =>
      (await _call<Map<String, dynamic>>(function, params))['reason']
          as String?;

  @override
  Future<Team?> fetchTeam() async {
    final row = await _call<Map<String, dynamic>?>('get_team');
    return row == null ? null : Team.fromMap(row);
  }

  @override
  Future<TeamMatch?> fetchMatch() async {
    final row = await _call<Map<String, dynamic>?>('get_team_match');
    return row == null ? null : TeamMatch.fromMap(row);
  }

  @override
  Future<String?> create(String name) =>
      _refusal('create_team', {'p_name': name});

  @override
  Future<String> join(String code) async =>
      (await _call<Map<String, dynamic>>('join_team', {
            'p_code': code,
          }))['status']
          as String;

  @override
  Future<void> leave() => _call<bool>('leave_team');

  @override
  Future<String> fetchInviteCode() => _call<String>('get_team_invite_code');

  @override
  Future<String?> submitTips(String roundId, ChallengeTips tips) =>
      _refusal('submit_team_tips', {
        'p_round_id': roundId,
        'p_tips': [
          for (final MapEntry(:key, :value) in tips.entries)
            {'fixture_id': key, 'outcome': value.name},
        ],
      });

  @override
  Future<bool> rename(String name) =>
      _call<bool>('rename_team', {'p_name': name});

  @override
  Future<bool> remove(String memberId) =>
      _call<bool>('remove_team_member', {'p_member_id': memberId});

  @override
  Future<bool> handOver(String memberId) =>
      _call<bool>('hand_over_team', {'p_member_id': memberId});

  @override
  Future<bool> resetInvites() => _call<bool>('reset_team_invites');
}
