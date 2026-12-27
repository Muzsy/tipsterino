import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/teams/data/teams_repository.dart';
import 'package:tipsterino/src/features/teams/domain/team.dart';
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
  bool isCaptain = true,
  int maxMembers = 10,
  List<String> latest = const ['won', 'lost', 'won'],
  String? newcomer,
}) => Team.fromMap({
  'id': 'team',
  'name': name,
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

class FakeTeamsRepository implements TeamsRepository {
  Team? team;
  TeamMatch? match;
  bool fails = false;

  /// Given to [create] and [submitTips].
  String? refusal;
  String joinAnswer = 'joined';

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
  Future<bool> rename(String name) async => _do('rename $name', true);

  @override
  Future<bool> remove(String memberId) async => _do('remove $memberId', true);

  @override
  Future<bool> handOver(String memberId) async =>
      _do('hand over $memberId', true);

  @override
  Future<bool> resetInvites() async => _do('reset invites', true);
}
