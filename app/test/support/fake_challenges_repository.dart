import 'package:tipsterino/src/features/challenges/data/challenges_repository.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

/// A match of the answer of `get_challenge`.
Map<String, dynamic> testChallengeMatch(
  int id, {
  String home = 'Paks',
  String away = 'MTK',
  String kickoffAt = '2030-01-10T17:00:00+00:00',
  String? result,
  String? mine,
  String? theirs,
}) => {
  'fixture_id': id,
  'league_name': 'NB I',
  'home_team': home,
  'away_team': away,
  'kickoff_at': kickoffAt,
  'home_goals': result == null || result == 'void' ? null : 2,
  'away_goals': result == null || result == 'void' ? null : 1,
  'odds_home': 2.1,
  'odds_draw': 3.3,
  'odds_away': 3.4,
  'result': result,
  'my_outcome': mine,
  'their_outcome': theirs,
};

Challenge testChallenge(
  String id, {
  String status = 'invited',
  bool isChallenger = false,
  String? result,
  String? closedAt,
  double myPoints = 0,
  double theirPoints = 0,
  List<Map<String, dynamic>>? matches,
  List<Map<String, dynamic>>? questions,
  Map<String, dynamic>? style,
  String? giftCelebration,
}) => Challenge.fromMap({
  'id': id,
  'status': status,
  'is_challenger': isChallenger,
  'closes_at': '2030-01-10T16:58:00+00:00',
  'closed_at': closedAt,
  'opponent': {'id': 'zsofi', 'nickname': 'Zsófi', 'avatar_key': 'owl'},
  'result': result,
  'my_points': myPoints,
  'their_points': theirPoints,
  'record': {'won': 2, 'lost': 1, 'draw': 0},
  'matches': matches ?? [testChallengeMatch(1), testChallengeMatch(2)],
  'questions': ?questions,
  'style': ?style,
  'gift_celebration': ?giftCelebration,
});

class FakeChallengesRepository implements ChallengesRepository {
  List<Challenge> open = [];
  List<Challenge> closed = [];
  bool fails = false;
  int left = 2;
  Set<String> declinedToday = {};

  /// Given to new challenges and to tips; an [Exception] is thrown.
  Object? answer;
  final sent = <({String id, ChallengeTips tips})>[];
  final requestIds = <String>[];

  @override
  Future<List<Challenge>> fetchAll({required bool closed}) async {
    if (fails) throw Exception('offline');
    return closed ? this.closed : open;
  }

  @override
  Future<Challenge?> fetch(String id) async =>
      [...open, ...closed].where((challenge) => challenge.id == id).firstOrNull;

  @override
  Future<int> fetchLeft() async => left;

  @override
  Future<Set<String>> fetchDeclinedToday() async => declinedToday;

  Future<ChallengeAnswer> _answer(String id, ChallengeTips tips) async {
    sent.add((id: id, tips: tips));
    if (answer case final ChallengeAnswer answer) return answer;
    throw answer!;
  }

  @override
  Future<ChallengeAnswer> create({
    required String requestId,
    required String friendId,
    required ChallengeTips tips,
  }) {
    requestIds.add(requestId);
    return _answer(friendId, tips);
  }

  @override
  Future<ChallengeAnswer> submitTips(String id, ChallengeTips tips) =>
      _answer(id, tips);

  @override
  Future<bool> decline(String id) async {
    final index = open.indexWhere((challenge) => challenge.id == id);
    if (index < 0) return false;
    open.removeAt(index);
    closed.add(testChallenge(id, status: 'declined'));
    return true;
  }
}
