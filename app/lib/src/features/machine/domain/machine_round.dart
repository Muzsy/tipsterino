import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

/// Matches against the machine, those of the week or chosen by the user, scored
/// like a challenge. See
/// docs/core_logic/machine.md.
class MachineRound {
  const MachineRound({
    required this.id,
    required this.closesAt,
    required this.closedAt,
    required this.winXp,
    required this.myPoints,
    required this.machinePoints,
    required this.hasTipped,
    required this.isStartedToday,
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
      closedAt: DateTime.tryParse(map['closed_at'] as String? ?? ''),
      winXp: map['win_xp'] as int,
      myPoints: (map['my_points'] as num).toDouble(),
      machinePoints: (map['machine_points'] as num).toDouble(),
      hasTipped: map['has_tipped'] as bool,
      // An older server does not send it.
      isStartedToday: map['started_today'] == true,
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

  /// Null until the last match is decided.
  final DateTime? closedAt;
  final int winXp;
  final double myPoints;
  final double machinePoints;
  final bool hasTipped;

  /// Whether it is one of the games the user may start today.
  final bool isStartedToday;

  /// Null until the round is over, and for somebody who did not tip.
  final ChallengeResult? result;

  /// All finished rounds of the user.
  final ({int won, int draw, int lost}) record;

  /// The other side of each one is the machine.
  final List<ChallengeMatch> matches;

  bool get isFinished => closedAt != null;

  bool isOpenAt(DateTime now) => !isFinished && now.isBefore(closesAt);

  /// Whether the user has something to see or to do here.
  bool isActiveAt(DateTime now) => hasTipped || isOpenAt(now);

  int get undecided => matches.where((match) => !match.isDecided).length;
}

/// What the server answered to starting a game on chosen matches.
sealed class MachineGameAnswer {
  const MachineGameAnswer();

  factory MachineGameAnswer.fromMap(Map<String, dynamic> map) =>
      map['status'] == 'rejected'
      ? MachineGameRefused(
          map['reason'] as String,
          min: map['min'] as int?,
          max: map['max'] as int?,
          limit: map['limit'] as int?,
        )
      : MachineGameStarted(
          MachineRound.fromMap(map['game'] as Map<String, dynamic>),
        );
}

class MachineGameStarted extends MachineGameAnswer {
  const MachineGameStarted(this.game);

  final MachineRound game;
}

class MachineGameRefused extends MachineGameAnswer {
  const MachineGameRefused(this.reason, {this.min, this.max, this.limit});

  /// Code of the server, see docs/core_logic/machine.md.
  final String reason;
  final int? min;
  final int? max;
  final int? limit;
}
