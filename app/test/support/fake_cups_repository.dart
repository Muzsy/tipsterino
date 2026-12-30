import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/cups/data/cups_repository.dart';
import 'package:tipsterino/src/features/cups/domain/cup.dart';

Map<String, dynamic> testCupPlayer(
  String nickname, {
  bool isMe = false,
  num points = 0,
  int hits = 0,
  int place = 1,
  bool isWinner = false,
  String avatar = 'fox',
}) => {
  'user_id': 'id-$nickname',
  'nickname': nickname,
  'avatar_key': avatar,
  'is_me': isMe,
  'points': points,
  'hits': hits,
  'place': place,
  'is_winner': isWinner,
};

Map<String, dynamic> testCupRound(
  int number, {
  required String closesAt,
  bool isFinished = false,
  bool hasTipped = false,
  num? points,
  bool isDropped = false,
}) => {
  'id': 'r$number',
  'number': number,
  'closes_at': closesAt,
  'closed_at': isFinished ? closesAt : null,
  'has_tipped': hasTipped,
  'points': points,
  'is_dropped': isDropped,
};

/// A row of `list_cups()`, by default a new cup of the user.
Map<String, dynamic> testCup({
  String id = 'c1',
  String name = 'Kispad Kupa',
  int trophy = 1,
  int edition = 1,
  String rhythm = 'week',
  int length = 4,
  bool isOrganiser = true,
  bool hasJoined = true,
  bool isJoinable = true,
  bool isFinished = false,
  bool hasNext = false,
  List<Map<String, dynamic>>? players,
  List<Map<String, dynamic>> invited = const [],
  List<Map<String, dynamic>> rounds = const [],
  List<Map<String, dynamic>> history = const [],
}) => {
  'id': id,
  'name': name,
  'trophy': trophy,
  'edition': edition,
  'rhythm': rhythm,
  'length': length,
  'created_at': '2026-12-26T10:00:00+00:00',
  'closed_at': isFinished ? '2026-12-27T10:00:00+00:00' : null,
  'is_organiser': isOrganiser,
  'organiser': {
    'user_id': 'id-Zsófi',
    'nickname': 'Zsófi',
    'avatar_key': 'owl',
  },
  'has_joined': hasJoined,
  'is_joinable': isJoinable,
  'min_players': 4,
  'max_players': 16,
  'matches_per_round': rhythm == 'day' ? 3 : 5,
  'code': isOrganiser && !isFinished ? 'abcdefghij' : null,
  'has_next': hasNext,
  'players': players ?? [testCupPlayer('Zsófi', isMe: isOrganiser)],
  'invited': invited,
  'rounds': rounds,
  'history': history,
};

class FakeCupsRepository implements CupsRepository {
  List<Map<String, dynamic>> cups = [];
  Map<String, dynamic>? round;
  List<CupTrophy> wins = [];
  bool fails = false;

  /// The reason a new cup is refused.
  String? refusal;
  bool hasBetaPerkNotice = false;
  String inviteAnswer = 'invited';
  String joinAnswer = 'joined';
  String tipsAnswer = 'saved';

  final created =
      <({String name, CupTrophy trophy, CupRhythm rhythm, int length})>[];
  final invited = <String>[];
  final answers = <bool>[];
  final joined = <String>[];
  final left = <String>[];
  final sent = <ChallengeTips>[];

  @override
  Future<List<Cup>> fetchCups() async {
    if (fails) throw Exception('offline');
    return cups.map(Cup.fromMap).toList();
  }

  @override
  Future<CupRoundTips?> fetchRound(String roundId) async =>
      round == null ? null : CupRoundTips.fromMap(round!);

  @override
  Future<List<CupTrophy>> fetchWins(String? userId) async => wins;

  CupAnswer _start(Map<String, dynamic> cup) {
    if (refusal != null) return (cup: null, refusal: refusal);
    cups.insert(0, cup);
    return (cup: Cup.fromMap(cup), refusal: null);
  }

  @override
  Future<CupAnswer> create({
    required String requestId,
    required String name,
    required CupTrophy trophy,
    required CupRhythm rhythm,
    required int length,
  }) async {
    created.add((name: name, trophy: trophy, rhythm: rhythm, length: length));
    return _start(
      testCup(
        id: 'c2',
        name: name,
        trophy: trophy.number,
        rhythm: rhythm.name,
        length: length,
      ),
    );
  }

  @override
  Future<bool> takeBetaPerkNotice() async {
    final isFirst = hasBetaPerkNotice;
    hasBetaPerkNotice = false;
    return isFirst;
  }

  @override
  Future<CupAnswer> repeat(String cupId) async =>
      _start(testCup(id: 'next', edition: 2));

  @override
  Future<String> invite(String cupId, String userId) async {
    invited.add(userId);
    return inviteAnswer;
  }

  @override
  Future<String> answerInvitation(String cupId, {required bool accept}) async {
    answers.add(accept);
    if (accept) {
      cups.firstWhere((cup) => cup['id'] == cupId)['has_joined'] = true;
      return 'joined';
    }
    cups.removeWhere((cup) => cup['id'] == cupId);
    return 'declined';
  }

  @override
  Future<({String status, String? cupId})> join(String code) async {
    joined.add(code);
    return (status: joinAnswer, cupId: joinAnswer == 'joined' ? 'c1' : null);
  }

  @override
  Future<void> leave(String cupId) async {
    left.add(cupId);
    cups.removeWhere((cup) => cup['id'] == cupId);
  }

  @override
  Future<String> submitTips(String roundId, ChallengeTips tips) async {
    sent.add(tips);
    return tipsAnswer;
  }
}
