import 'dart:async';

import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/teams/data/teams_repository.dart';
import 'package:tipsterino/src/features/teams/domain/team.dart';
import 'package:tipsterino/src/features/teams/domain/team_challenge.dart';
import 'package:tipsterino/src/features/teams/domain/team_invitation.dart';
import 'package:tipsterino/src/features/teams/domain/team_match.dart';

import 'fake_challenges_repository.dart';

Map<String, dynamic> _user(String? name) => {
  'user_id': name,
  'nickname': name,
  'avatar_key': name == null ? null : 'owl',
};

/// The answer of `get_team`: me, Zsófi, a member hidden by a block,
/// and [newcomer].
Team testTeam({
  String name = 'Keddi Kispad',
  String? crest,
  bool isCaptain = true,
  int maxMembers = 10,
  List<String> latest = const ['won', 'lost', 'won'],
  String? newcomer,
}) => Team.fromMap({
  'id': 'team',
  'name': name,
  'crest': crest,
  'is_captain': isCaptain,
  'max_members': maxMembers,
  'members': [
    {
      ..._user('Me'),
      'member_id': 'm1',
      'is_me': true,
      'is_captain': isCaptain,
      'is_resting': false,
    },
    {
      ..._user('Zsófi'),
      'member_id': 'm2',
      'is_me': false,
      'is_captain': !isCaptain,
      'is_resting': true,
    },
    {
      ..._user(null),
      'member_id': 'm3',
      'is_me': false,
      'is_captain': false,
      'is_resting': false,
    },
    if (newcomer != null)
      {
        ..._user(newcomer),
        'member_id': 'm4',
        'is_me': false,
        'is_captain': false,
        'is_resting': false,
      },
  ],
  'record': {
    'won': latest.where((result) => result == 'won').length,
    'draw': latest.where((result) => result == 'draw').length,
    'lost': latest.where((result) => result == 'lost').length,
    'latest': latest,
  },
});

/// The answer of `get_team_match`. Tipping closes at 16:58.
TeamMatch testTeamMatch({
  bool canTip = true,
  bool iTipped = false,
  String? result,
  String opponentKind = 'team',
  String? opponentName = 'Iroda FC',
  String? opponentCrest,
  List<Map<String, dynamic>>? matches,
  List<Map<String, dynamic>>? questions,
}) => TeamMatch.fromMap({
  'round_id': 'round',
  'week': '2030-01-07',
  'closed_at': result == null ? null : '2030-01-13T20:00:00+00:00',
  'my_points': 2.5,
  'their_points': 1.38,
  'opponent_kind': opponentKind,
  'opponent_name': opponentName,
  'opponent_crest': opponentCrest,
  'result': result,
  'closes_at': '2030-01-10T16:58:00+00:00',
  'can_tip': canTip,
  'win_xp': 30,
  'min_tippers': 3,
  'questions': ?questions,
  'players': [
    {
      ..._user('Me'),
      'is_me': true,
      'has_tipped': iTipped,
      'points': iTipped ? 5.5 : null,
      'hits': iTipped ? 2 : null,
    },
    {
      ..._user('Zsófi'),
      'is_me': false,
      'has_tipped': false,
      'points': null,
      'hits': null,
    },
  ],
  'matches':
      matches ??
      [
        {...testChallengeMatch(1), 'tips': null},
        {...testChallengeMatch(2), 'tips': null},
      ],
});

/// A row of `list_team_invitations`.
TeamInvitation testTeamInvitation(String inviter, String team) =>
    TeamInvitation.fromMap({
      ..._user(inviter),
      'id': 'to $team',
      'team_name': team,
      'member_count': 4,
      'max_members': 10,
      'created_at': '2030-01-01T12:00:00+00:00',
    });

/// A row of `list_team_invitees`.
TeamInvitee testTeamInvitee(String name, [String state = 'free']) =>
    TeamInvitee.fromMap({..._user(name), 'state': state});

Map<String, dynamic> _rival(String name, {int members = 4, int won = 3}) => {
  'team_id': name,
  'name': name,
  'crest': null,
  'member_count': members,
  'won': won,
  'draw': 0,
  'lost': 0,
};

/// A row of `list_challengeable_teams`.
ChallengeableTeam testRival(
  String name, {
  int members = 4,
  int won = 3,
  bool isChallenged = false,
}) => ChallengeableTeam.fromMap({
  ..._rival(name, members: members, won: won),
  'is_challenged': isChallenged,
});

/// The answer of `get_team_challenges`.
TeamChallenges testTeamChallenges({
  String? opponent,
  List<String> received = const [],
  bool isBigEnough = true,
  bool isListed = true,
}) => TeamChallenges.fromMap({
  'is_listed': isListed,
  'is_big_enough': isBigEnough,
  'min_members': 3,
  'max_open': 3,
  'opens_at': '2030-01-15T09:00:00+00:00',
  'opponent': opponent == null ? null : _rival(opponent),
  'received': [
    for (final name in received) {..._rival(name), 'id': 'from $name'},
  ],
});

class FakeTeamsRepository implements TeamsRepository {
  Team? team;
  TeamMatch? match;
  bool fails = false;

  /// Given to [create] and [submitTips].
  String? refusal;
  String joinAnswer = 'joined';

  String invitationAnswer = 'joined';
  List<TeamInvitation> invitations = [];
  List<TeamInvitee> friends = [];

  /// Found by name.
  List<TeamInvitee> players = [];

  /// What was done, in order.
  final calls = <String>[];
  final sent = <ChallengeTips>[];

  T _do<T>(String call, T answer) {
    if (fails) throw Exception('offline');
    calls.add(call);
    return answer;
  }

  @override
  Future<Team?> fetchTeam() async => fails ? throw Exception('offline') : team;

  @override
  Future<TeamMatch?> fetchMatch() async =>
      fails ? throw Exception('offline') : match;

  List<TeamMatchScore> past = [];

  @override
  Future<List<TeamMatchScore>> fetchPastMatches() async =>
      fails ? throw Exception('offline') : past;

  @override
  Future<String?> create(String name) async {
    if (refusal == null) team = testTeam(latest: []);
    return _do('create $name', refusal);
  }

  @override
  Future<String> join(String code) async {
    if (joinAnswer == 'joined') team = testTeam(isCaptain: false);
    return _do('join $code', joinAnswer);
  }

  @override
  Future<void> leave() async {
    team = null;
    match = null;
    _do('leave', null);
  }

  @override
  Future<String> fetchInviteCode() async {
    inviteCodeCalls++;
    return 'teamcode';
  }

  int inviteCodeCalls = 0;

  @override
  Future<String?> submitTips(String roundId, ChallengeTips tips) async {
    sent.add(tips);
    return _do('tips $roundId', refusal);
  }

  @override
  Stream<List<TeamInvitation>> watchInvitations() => Stream.value(invitations);

  @override
  Future<String> answerInvitation(String id, {required bool accept}) async {
    final answer = accept ? invitationAnswer : 'declined';
    _do('answer $id $accept', null);
    if (answer == 'joined') {
      team = testTeam(isCaptain: false);
      invitations = [];
    } else if (answer == 'declined' || answer == 'invalid') {
      invitations = [...invitations]..removeWhere((it) => it.id == id);
    }
    return answer;
  }

  @override
  Future<List<TeamInvitee>> fetchInvitees({String? search}) async => fails
      ? throw Exception('offline')
      : search == null
      ? friends
      : [
          for (final player in players)
            if (player.profile.nickname.contains(search)) player,
        ];

  @override
  Future<String?> invite(String userId) async {
    TeamInvitee mark(TeamInvitee it) =>
        it.profile.id == userId ? testTeamInvitee(userId, 'invited') : it;
    if (refusal == null) {
      friends = [...friends.map(mark)];
      players = [...players.map(mark)];
    }
    return _do('invite $userId', refusal);
  }

  TeamChallenges? challenges;
  List<ChallengeableTeam> rivals = [];

  /// Given to [challenge].
  String? challengeRefusal;
  String challengeAnswer = 'accepted';

  @override
  Future<TeamChallenges?> fetchChallenges() async =>
      fails ? throw Exception('offline') : challenges;

  @override
  Future<List<ChallengeableTeam>> fetchChallengeableTeams() async =>
      fails ? throw Exception('offline') : rivals;

  @override
  Future<String?> challenge(String teamId) async {
    if (challengeRefusal == null) {
      rivals = [
        for (final it in rivals)
          it.team.id == teamId ? testRival(teamId, isChallenged: true) : it,
      ];
    }
    return _do('challenge $teamId', challengeRefusal);
  }

  @override
  Future<String> answerChallenge(String id, {required bool accept}) async {
    final answer = accept ? challengeAnswer : 'declined';
    challenges = testTeamChallenges(
      opponent: answer == 'accepted' ? id.replaceFirst('from ', '') : null,
    );
    return _do('answer $id $accept', answer);
  }

  @override
  Future<bool> setListed(bool isListed) async {
    challenges = testTeamChallenges(isListed: isListed);
    return _do('listed $isListed', true);
  }

  @override
  Future<bool> rename(String name) async => _do('rename $name', true);

  @override
  Future<bool> remove(String memberId) async => _do('remove $memberId', true);

  @override
  Future<bool> handOver(String memberId) async =>
      _do('hand over $memberId', true);

  @override
  Future<bool> resetInvites() async => _do('reset invites', true);
}
