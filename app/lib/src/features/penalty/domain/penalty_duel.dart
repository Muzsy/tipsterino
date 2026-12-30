import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// Where a ball or a keeper goes, seen from the screen.
enum PenaltyDirection {
  left,
  middle,
  right;

  static PenaltyDirection? tryParse(Object? value) =>
      values.where((direction) => direction.name == value).firstOrNull;
}

/// `sent` is one whose shots and dives the creator gave in advance.
enum PenaltyMode { machine, live, sent }

/// Every way to end without a result is [over].
enum PenaltyStatus { invited, playing, finished, declined, over }

/// A kick that is over.
class PenaltyKick {
  const PenaltyKick({
    required this.turn,
    required this.isMine,
    required this.shot,
    required this.dive,
  });

  final int turn;

  /// Whether the user shot.
  final bool isMine;
  final PenaltyDirection shot;
  final PenaltyDirection dive;

  bool get isGoal => shot != dive;
}

/// The kick that is being chosen.
class PenaltyTurn {
  const PenaltyTurn({
    required this.turn,
    required this.isMine,
    required this.hint,
    required this.myChoice,
    required this.timeLeft,
  });

  final int turn;

  /// Whether the user shoots.
  final bool isMine;

  /// Where the shooter says it goes.
  final PenaltyDirection? hint;

  /// Null until the server has it.
  final PenaltyDirection? myChoice;

  /// Null when there is no hurry.
  final Duration? timeLeft;
}

/// Five shots and five dives by turns. See docs/core_logic/penalty_duels.md.
class PenaltyDuel {
  const PenaltyDuel({
    required this.id,
    required this.mode,
    required this.status,
    required this.isCreator,
    required this.createdAt,
    required this.expiresAt,
    required this.closedAt,
    required this.opponent,
    required this.result,
    required this.xp,
    required this.nextWinXp,
    required this.kicks,
    required this.current,
  });

  /// Parses the answer of the `get_penalty_duel` database function.
  factory PenaltyDuel.fromMap(Map<String, dynamic> map) {
    final opponent = map['opponent'] as Map<String, dynamic>?;
    final current = map['current'] as Map<String, dynamic>?;
    final msLeft = current?['ms_left'] as int?;
    return PenaltyDuel(
      id: map['id'] as String,
      mode: PenaltyMode.values.byName(map['mode'] as String),
      status: switch (map['status']) {
        'invited' => PenaltyStatus.invited,
        'playing' => PenaltyStatus.playing,
        'finished' => PenaltyStatus.finished,
        'declined' => PenaltyStatus.declined,
        _ => PenaltyStatus.over,
      },
      isCreator: map['is_creator'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      expiresAt: DateTime.parse(map['expires_at'] as String),
      closedAt: DateTime.tryParse(map['closed_at'] as String? ?? ''),
      opponent: opponent == null ? null : FriendProfile.fromMap(opponent),
      result: ChallengeResult.values
          .where((result) => result.name == map['result'])
          .firstOrNull,
      xp: map['xp'] as int,
      nextWinXp: map['next_win_xp'] as int,
      kicks: [
        for (final kick
            in (map['kicks'] as List<dynamic>).cast<Map<String, dynamic>>())
          PenaltyKick(
            turn: kick['turn'] as int,
            isMine: kick['is_mine'] as bool,
            shot: PenaltyDirection.values.byName(kick['shot'] as String),
            dive: PenaltyDirection.values.byName(kick['dive'] as String),
          ),
      ],
      current: current == null
          ? null
          : PenaltyTurn(
              turn: current['turn'] as int,
              isMine: current['is_mine'] as bool,
              hint: PenaltyDirection.tryParse(current['hint']),
              myChoice: PenaltyDirection.tryParse(current['my_choice']),
              timeLeft: msLeft == null ? null : Duration(milliseconds: msLeft),
            ),
    );
  }

  final String id;
  final PenaltyMode mode;
  final PenaltyStatus status;
  final bool isCreator;
  final DateTime createdAt;

  /// Until when it can be accepted, or answered when it was sent.
  final DateTime expiresAt;
  final DateTime? closedAt;

  /// Null for the machine.
  final FriendProfile? opponent;
  final ChallengeResult? result;

  /// What the user got for it.
  final int xp;

  /// What another win is worth today.
  final int nextWinXp;
  final List<PenaltyKick> kicks;

  /// Null when it is over, and for the creator of one that was sent.
  final PenaltyTurn? current;

  /// How many kicks each side has before sudden death.
  static const kicksPerSide = 5;

  bool get isOpen =>
      status == PenaltyStatus.invited || status == PenaltyStatus.playing;

  /// Whether the opponent waits for the user to accept or to answer.
  bool isWaitingAt(DateTime now) => switch (mode) {
    PenaltyMode.machine => false,
    PenaltyMode.sent => isOpen && !isCreator && now.isBefore(expiresAt),
    PenaltyMode.live =>
      status == PenaltyStatus.playing ||
          status == PenaltyStatus.invited &&
              !isCreator &&
              now.isBefore(expiresAt),
  };
}

/// Somebody to play against.
typedef PenaltyFriend = ({FriendProfile profile, bool isHere});

class PenaltyOpponents {
  const PenaltyOpponents({required this.machineLeft, required this.friends});

  factory PenaltyOpponents.fromMap(Map<String, dynamic> map) =>
      PenaltyOpponents(
        machineLeft: map['machine_left'] as int,
        friends: [
          for (final friend
              in (map['friends'] as List<dynamic>).cast<Map<String, dynamic>>())
            (
              profile: FriendProfile.fromMap(friend),
              isHere: friend['is_here'] as bool,
            ),
        ],
      );

  /// Duels against the machine that can still be started today.
  final int machineLeft;

  /// Who is here first.
  final List<PenaltyFriend> friends;
}

/// What the server answered to starting, accepting or playing a duel.
sealed class PenaltyAnswer {
  const PenaltyAnswer();

  factory PenaltyAnswer.fromMap(Map<String, dynamic> map) =>
      map['status'] == 'rejected'
      ? PenaltyRefused(map['reason'] as String, limit: map['limit'] as int?)
      : PenaltyAccepted(
          PenaltyDuel.fromMap(map['duel'] as Map<String, dynamic>),
        );
}

class PenaltyAccepted extends PenaltyAnswer {
  const PenaltyAccepted(this.duel);

  final PenaltyDuel duel;
}

class PenaltyRefused extends PenaltyAnswer {
  const PenaltyRefused(this.reason, {this.limit});

  /// Code of the server, see docs/core_logic/penalty_duels.md.
  final String reason;
  final int? limit;
}
