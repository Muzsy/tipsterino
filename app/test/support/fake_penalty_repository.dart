import 'package:tipsterino/src/features/penalty/data/penalty_repository.dart';
import 'package:tipsterino/src/features/penalty/domain/penalty_duel.dart';

/// A kick of the answer of `get_penalty_duel`.
Map<String, dynamic> testKick(
  int turn, {
  required bool isMine,
  String shot = 'left',
  String dive = 'right',
}) => {'turn': turn, 'is_mine': isMine, 'shot': shot, 'dive': dive};

Map<String, dynamic> testTurn(
  int turn, {
  required bool isMine,
  String? hint,
  String? myChoice,
  int? msLeft,
}) => {
  'turn': turn,
  'is_mine': isMine,
  'hint': hint,
  'my_choice': myChoice,
  'ms_left': msLeft,
};

PenaltyDuel testPenalty(
  String id, {
  String mode = 'machine',
  String status = 'playing',
  bool isCreator = true,
  String? result,
  int xp = 0,
  int nextWinXp = 5,
  List<Map<String, dynamic>> kicks = const [],
  Map<String, dynamic>? current,
}) => PenaltyDuel.fromMap({
  'id': id,
  'mode': mode,
  'status': status,
  'is_creator': isCreator,
  'created_at': '2030-01-09T11:00:00+00:00',
  'expires_at': '2030-01-10T11:00:00+00:00',
  'closed_at': status == 'finished' ? '2030-01-09T11:30:00+00:00' : null,
  'opponent': mode == 'machine'
      ? null
      : {'id': 'zsofi', 'nickname': 'Zsófi', 'avatar_key': 'owl'},
  'result': result,
  'xp': xp,
  'next_win_xp': nextWinXp,
  'kicks': kicks,
  'current': current,
});

typedef PenaltyChoice = ({
  int turn,
  PenaltyDirection direction,
  PenaltyDirection? hint,
});

/// Knows one duel at a time; the tests say what comes next.
class FakePenaltyRepository implements PenaltyRepository {
  List<PenaltyDuel> all = [];
  PenaltyDuel? duel;
  PenaltyOpponents opponents = const PenaltyOpponents(
    machineLeft: 3,
    friends: [],
  );

  /// Answers to starting, accepting and choosing in this order; an [Exception]
  /// is thrown.
  final answers = <Object>[];
  final started =
      <
        ({
          String requestId,
          String? friendId,
          List<PenaltyDirection>? shots,
          List<PenaltyDirection>? dives,
        })
      >[];
  final answered = <bool>[];
  final hints = <PenaltyDirection>[];
  final chosen = <PenaltyChoice>[];
  int presences = 0;

  Future<PenaltyAnswer> _answer() async {
    final answer = answers.removeAt(0);
    if (answer is PenaltyDuel) return PenaltyAccepted(duel = answer);
    if (answer is PenaltyAnswer) return answer;
    throw answer;
  }

  @override
  Future<List<PenaltyDuel>> fetchAll() async => all;

  @override
  Future<PenaltyDuel?> fetch(String duelId) async => duel;

  @override
  Future<PenaltyOpponents> fetchOpponents() async => opponents;

  @override
  Future<PenaltyAnswer> start({
    required String requestId,
    String? friendId,
    List<PenaltyDirection>? shots,
    List<PenaltyDirection>? dives,
  }) {
    started.add((
      requestId: requestId,
      friendId: friendId,
      shots: shots == null ? null : [...shots],
      dives: dives == null ? null : [...dives],
    ));
    return _answer();
  }

  @override
  Future<PenaltyAnswer> answer(String duelId, {required bool isAccepted}) {
    answered.add(isAccepted);
    return _answer();
  }

  @override
  Future<void> hint(
    String duelId,
    int turn,
    PenaltyDirection direction,
  ) async => hints.add(direction);

  @override
  Future<PenaltyAnswer> choose(
    String duelId,
    int turn,
    PenaltyDirection direction, {
    PenaltyDirection? hint,
  }) {
    chosen.add((turn: turn, direction: direction, hint: hint));
    return _answer();
  }

  @override
  Future<void> reportPresence() async => presences++;
}
