import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/live_query.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

import '../domain/team.dart';
import '../domain/team_challenge.dart';
import '../domain/team_invitation.dart';
import '../domain/team_match.dart';

/// See docs/core_logic/teams.md. Refusals are the codes of the server.
abstract class TeamsRepository {
  /// Null without a team.
  Future<Team?> fetchTeam();

  /// The latest weekly match. Null without a team or a match.
  Future<TeamMatch?> fetchMatch();

  /// The matches that are over, the latest first.
  Future<List<TeamMatchScore>> fetchPastMatches();

  /// Null when the team was created, otherwise why not.
  Future<String?> create(String name);

  /// `joined`, `member`, `in_team`, `full`, `invalid` or `rate_limited`.
  Future<String> join(String code);

  Future<void> leave();

  /// The user's own code to invite into the team.
  Future<String> fetchInviteCode();

  /// Null when the tips were saved, otherwise why not.
  Future<String?> submitTips(String roundId, ChallengeTips tips);

  /// The invitations that wait for the user's answer, newest first, kept up to
  /// date.
  Stream<List<TeamInvitation>> watchInvitations();

  /// `joined`, `declined`, `in_team`, `full` or `invalid`.
  Future<String> answerInvitation(String id, {required bool accept});

  /// The friends, or the players whose username contains [search].
  Future<List<TeamInvitee>> fetchInvitees({String? search});

  /// Null when the player is invited, otherwise why not.
  Future<String?> invite(String userId);

  /// Where the team stands with its next opponent. Null without a team.
  Future<TeamChallenges?> fetchChallenges();

  Future<List<ChallengeableTeam>> fetchChallengeableTeams();

  /// Null when the team is challenged, or agreed with when it had challenged the
  /// user's, otherwise why not.
  Future<String?> challenge(String teamId);

  /// `accepted`, `declined`, `too_small` or `invalid`.
  Future<String> answerChallenge(String id, {required bool accept});

  // The rights of the captain. Each returns whether it was done.
  Future<bool> setListed(bool isListed);
  Future<bool> rename(String name);
  Future<bool> remove(String memberId);
  Future<bool> handOver(String memberId);

  /// No invite of the team that was sent so far works afterwards.
  Future<bool> resetInvites();
}

class SupabaseTeamsRepository implements TeamsRepository {
  const SupabaseTeamsRepository(this._client, this._userId);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;
  final String _userId;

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
  Future<List<TeamMatchScore>> fetchPastMatches() async => [
    for (final row in await _call<List<dynamic>>('list_team_matches'))
      TeamMatchScore.fromMap(row as Map<String, dynamic>),
  ];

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
  Stream<List<TeamInvitation>> watchInvitations() => watchUserRows(
    _client,
    table: 'team_invitations',
    userColumns: const ['invitee_id'],
    userId: _userId,
    fetch: () async => [
      for (final row in await _call<List<dynamic>>('list_team_invitations'))
        TeamInvitation.fromMap(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<String> answerInvitation(String id, {required bool accept}) =>
      _call<String>('answer_team_invitation', {
        'p_invitation_id': id,
        'p_accept': accept,
      });

  @override
  Future<List<TeamInvitee>> fetchInvitees({String? search}) async => [
    for (final row in await _call<List<dynamic>>('list_team_invitees', {
      'p_search': search,
    }))
      TeamInvitee.fromMap(row as Map<String, dynamic>),
  ];

  @override
  Future<String?> invite(String userId) =>
      _refusal('invite_to_team', {'p_user_id': userId});

  @override
  Future<TeamChallenges?> fetchChallenges() async {
    final row = await _call<Map<String, dynamic>?>('get_team_challenges');
    return row == null ? null : TeamChallenges.fromMap(row);
  }

  @override
  Future<List<ChallengeableTeam>> fetchChallengeableTeams() async => [
    for (final row in await _call<List<dynamic>>('list_challengeable_teams'))
      ChallengeableTeam.fromMap(row as Map<String, dynamic>),
  ];

  @override
  Future<String?> challenge(String teamId) =>
      _refusal('challenge_team', {'p_team_id': teamId});

  @override
  Future<String> answerChallenge(String id, {required bool accept}) =>
      _call<String>('answer_team_challenge', {
        'p_challenge_id': id,
        'p_accept': accept,
      });

  @override
  Future<bool> setListed(bool isListed) =>
      _call<bool>('set_team_listed', {'p_is_listed': isListed});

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
