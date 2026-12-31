import 'package:tipsterino/src/features/more_less/data/more_less_repository.dart';
import 'package:tipsterino/src/features/more_less/domain/more_less_game.dart';

/// A player of the answer of `get_more_less_game`; without a [name] the machine.
Map<String, dynamic> testMoreLessPlayer(
  int seat, {
  String? name,
  bool isMe = false,
  String status = 'playing',
  bool isHere = true,
  int? place,
  bool hasAnswered = false,
}) => {
  'seat': seat,
  'is_me': isMe,
  'is_machine': name == null && !isMe,
  'id': isMe ? 'me' : name?.toLowerCase(),
  'nickname': isMe ? 'Ákos' : name,
  'avatar_key': isMe ? 'fox' : 'owl',
  'status': status,
  'is_here': isHere,
  'place': place,
  'has_answered': hasAnswered,
};

/// The first half: the value of a club is a secret after [known] of them.
Map<String, dynamic> testMoreLessRound({
  int round = 1,
  String topic = 'goals_for',
  String league = 'Premier League',
  List<(String, int)> items = const [
    ('Liverpool', 34),
    ('Fulham', 21),
    ('Arsenal', 38),
    ('Burnley', 14),
    ('Chelsea', 47),
    ('Newcastle', 29),
  ],
  int known = 1,
}) => {
  'round': round,
  'topic': topic,
  'league': league,
  'items': [
    for (final (index, (name, value)) in items.take(known + 1).indexed)
      {
        'id': 10 * round + index,
        'name': name,
        'club': name,
        if (index < known) 'value': value,
      },
  ],
};

Map<String, dynamic> testMoreLessAnswer(
  int turn,
  int seat, {
  String? answer = 'more',
  bool isCaptain = false,
  int goals = 1,
}) => {
  'turn': turn,
  'seat': seat,
  'answer': answer,
  'is_captain': isCaptain,
  'goals': goals,
};

Map<String, dynamic> testMoreLessTurn(
  int turn, {
  bool isPaused = false,
  String? myAnswer,
  int? msLeft,
}) => {
  'turn': turn,
  'is_paused': isPaused,
  'my_answer': myAnswer,
  'is_captain': false,
  'ms_left': msLeft,
};

MoreLessGame testMoreLess(
  String id, {
  String mode = 'machine',
  String status = 'playing',
  bool isCreator = true,
  bool isPrevious = false,
  bool isLive = false,
  String? result,
  int xp = 0,
  int nextWinXp = 5,
  List<Map<String, dynamic>>? players,
  List<Map<String, dynamic>>? rounds,
  List<Map<String, dynamic>> answers = const [],
  Map<String, dynamic>? current,
}) => MoreLessGame.fromMap({
  'id': id,
  'mode': mode,
  'status': status,
  'is_creator': isCreator,
  'is_previous': isPrevious,
  'created_at': '2030-01-09T11:00:00+00:00',
  'expires_at': '2030-01-10T11:00:00+00:00',
  'closed_at': status == 'finished' ? '2030-01-09T11:30:00+00:00' : null,
  'my_status': 'playing',
  'is_live': isLive,
  'result': result,
  'xp': xp,
  'next_win_xp': nextWinXp,
  'players':
      players ?? [testMoreLessPlayer(1, isMe: true), testMoreLessPlayer(2)],
  'rounds': rounds ?? [testMoreLessRound()],
  'answers': answers,
  'current': current,
});

/// Knows one game at a time; the tests say what comes next.
class FakeMoreLessRepository implements MoreLessRepository {
  List<MoreLessGame> all = [];
  MoreLessGame? game;
  MoreLessOptions options = const MoreLessOptions(
    machineLeft: 3,
    friends: [],
    leagues: [(id: 39, name: 'Premier League'), (id: 271, name: 'NB I')],
  );

  /// Replies to starting, accepting, going on and choosing in this order; an
  /// [Exception] is thrown.
  final replies = <Object>[];
  final started = <({List<String> friendIds, int? leagueId})>[];
  final answered = <bool>[];
  final chosen = <({int turn, MoreLessChoice choice, bool isCaptain})>[];
  int goneOn = 0;

  Future<MoreLessReply> _reply() async {
    final reply = replies.removeAt(0);
    if (reply is MoreLessGame) return MoreLessAccepted(game = reply);
    if (reply is MoreLessReply) return reply;
    throw reply;
  }

  @override
  Future<List<MoreLessGame>> fetchAll() async => all;

  @override
  Future<MoreLessGame?> fetch(String gameId) async => game;

  @override
  Future<MoreLessOptions> fetchOptions() async => options;

  @override
  Future<MoreLessReply> start({
    required String requestId,
    List<String> friendIds = const [],
    int? leagueId,
  }) {
    started.add((friendIds: friendIds, leagueId: leagueId));
    return _reply();
  }

  @override
  Future<MoreLessReply> answer(String gameId, {required bool isAccepted}) {
    answered.add(isAccepted);
    return _reply();
  }

  @override
  Future<MoreLessReply> goOn(String gameId) {
    goneOn++;
    return _reply();
  }

  @override
  Future<MoreLessReply> choose(
    String gameId,
    int turn,
    MoreLessChoice choice, {
    required bool isCaptain,
  }) {
    chosen.add((turn: turn, choice: choice, isCaptain: isCaptain));
    return _reply();
  }
}
