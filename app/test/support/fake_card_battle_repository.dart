import 'package:tipsterino/src/features/card_battle/data/card_battle_repository.dart';
import 'package:tipsterino/src/features/card_battle/domain/card_battle.dart';

Map<String, dynamic> testCard(
  int number,
  String club,
  int goals,
  int form,
  int place, {
  int? round,
  bool isPrevious = false,
}) => {
  'number': number,
  'club': club,
  'goals': goals,
  'form': form,
  'place': place,
  'results': isPrevious ? null : 'WDWLW',
  'round': round,
};

/// The hand of the user; [laid] says which card was laid in which round.
List<Map<String, dynamic>> testHand({
  Map<int, int> laid = const {},
  bool isPrevious = false,
}) => [
  for (final (index, (club, goals, form, place)) in const [
    ('Manchester City', 41, 10, 2),
    ('Liverpool', 38, 13, 3),
    ('Nottingham Forest', 24, 7, 9),
    ('Borussia Mönchengladbach', 19, 4, 13),
    ('Wolverhampton Wanderers', 12, 1, 20),
  ].indexed)
    testCard(
      index + 1,
      club,
      goals,
      form,
      place,
      round: laid[index + 1],
      isPrevious: isPrevious,
    ),
];

/// Over with a [winner] ("me", "other" or "draw"), open without one.
Map<String, dynamic> testCardRound(
  int round, {
  String topic = 'goals',
  bool isMine = true,
  int value = 1,
  String? winner,
}) => {
  'round': round,
  'topic': topic,
  'is_mine': isMine,
  'value': value,
  'is_over': winner != null,
  'winner': winner == 'draw' ? null : winner,
  'other_card': winner == null
      ? null
      : testCard(round, 'Everton', 24, 7, 11, round: round),
};

Map<String, dynamic> testCardTurn(
  int round, {
  bool isMine = true,
  int value = 1,
  int? msLeft,
}) => {'round': round, 'value': value, 'is_mine': isMine, 'ms_left': msLeft};

CardBattle testCardBattle(
  String id, {
  String mode = 'machine',
  String status = 'playing',
  bool isCreator = true,
  bool hasJoined = true,
  bool isLive = false,
  bool isPrevious = false,
  bool isTimedOut = false,
  String? result,
  int xp = 0,
  int nextWinXp = 5,
  String finalTopic = 'place',
  List<Map<String, dynamic>>? cards,
  List<Map<String, dynamic>> rounds = const [],
  Map<String, dynamic>? turn,
}) => CardBattle.fromMap({
  'id': id,
  'mode': mode,
  'status': status,
  'is_creator': isCreator,
  'has_joined': hasJoined,
  'is_live': isLive,
  'is_previous': isPrevious,
  'league': 'Premier League',
  'created_at': '2030-01-09T11:00:00+00:00',
  'expires_at': '2030-01-10T11:00:00+00:00',
  'closed_at': status == 'finished' ? '2030-01-09T11:30:00+00:00' : null,
  'opponent': mode == 'machine'
      ? null
      : {'id': 'zsofi', 'nickname': 'Zsófi', 'avatar_key': 'owl'},
  'result': result,
  'is_timed_out': isTimedOut,
  'xp': xp,
  'next_win_xp': nextWinXp,
  'final_topic': finalTopic,
  'cards': cards ?? testHand(isPrevious: isPrevious),
  'rounds': rounds,
  'turn': turn,
});

/// Knows one game at a time; the tests say what comes next.
class FakeCardBattleRepository implements CardBattleRepository {
  List<CardBattle> all = [];
  CardBattle? battle;
  CardBattleOptions options = const CardBattleOptions(
    machineLeft: 3,
    friends: [],
    leagues: [(id: 39, name: 'Premier League'), (id: 271, name: 'NB I')],
  );

  /// Replies to starting, accepting and laying in this order; an [Exception] is thrown.
  final replies = <Object>[];
  final started = <({String? friendId, int? leagueId, String? rematchOf})>[];
  final answered = <bool>[];
  final played = <({int round, int number, CardTopic? topic})>[];

  Future<CardBattleReply> _reply() async {
    final reply = replies.removeAt(0);
    if (reply is CardBattle) return CardBattleAccepted(battle = reply);
    if (reply is CardBattleReply) return reply;
    throw reply;
  }

  @override
  Future<List<CardBattle>> fetchAll() async => all;

  @override
  Future<CardBattle?> fetch(String battleId) async => battle;

  @override
  Future<CardBattleOptions> fetchOptions() async => options;

  @override
  Future<CardBattleReply> start({
    required String requestId,
    String? friendId,
    int? leagueId,
    String? rematchOf,
  }) {
    started.add((friendId: friendId, leagueId: leagueId, rematchOf: rematchOf));
    return _reply();
  }

  @override
  Future<CardBattleReply> answer(String battleId, {required bool isAccepted}) {
    answered.add(isAccepted);
    return _reply();
  }

  @override
  Future<CardBattleReply> play(
    String battleId,
    int round,
    int number,
    CardTopic? topic,
  ) {
    played.add((round: round, number: number, topic: topic));
    return _reply();
  }
}
