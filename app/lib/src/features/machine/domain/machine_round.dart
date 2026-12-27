import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

/// The weekly matches against the machine, scored like a challenge. See
/// docs/core_logic/machine.md.
class MachineRound {
  const MachineRound({
    required this.id,
    required this.closesAt,
    required this.isFinished,
    required this.winXp,
    required this.myPoints,
    required this.machinePoints,
    required this.hasTipped,
    required this.result,
    required this.record,
    required this.matches,
  });

  /// Parses the answer of the `get_machine_round` database function.
  factory MachineRound.fromMap(Map<String, dynamic> map) {
    final record = map['record'] as Map<String, dynamic>;
    final result = map['result'] as String?;
    return MachineRound(
      id: map['round_id'] as String,
      closesAt: DateTime.parse(map['closes_at'] as String),
      isFinished: map['closed_at'] != null,
      winXp: map['win_xp'] as int,
      myPoints: (map['my_points'] as num).toDouble(),
      machinePoints: (map['machine_points'] as num).toDouble(),
      hasTipped: map['has_tipped'] as bool,
      result: result == null ? null : ChallengeResult.values.byName(result),
      record: (
        won: record['won'] as int,
        draw: record['draw'] as int,
        lost: record['lost'] as int,
      ),
      matches: [
        for (final match in map['matches'] as List<dynamic>)
          ChallengeMatch.fromMap(match as Map<String, dynamic>),
      ],
    );
  }

  final String id;

  /// Tips can be given and changed until then.
  final DateTime closesAt;
  final bool isFinished;
  final int winXp;
  final double myPoints;
  final double machinePoints;
  final bool hasTipped;

  /// Null until the round is over, and for somebody who did not tip.
  final ChallengeResult? result;

  /// All finished rounds of the user.
  final ({int won, int draw, int lost}) record;

  /// The other side of each one is the machine.
  final List<ChallengeMatch> matches;

  bool isOpenAt(DateTime now) => !isFinished && now.isBefore(closesAt);

  int get undecided => matches.where((match) => !match.isDecided).length;
}
