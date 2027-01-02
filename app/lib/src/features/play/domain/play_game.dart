import 'package:tipsterino/src/features/football_quiz/domain/football_quiz.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/cups/domain/cup.dart';
import 'package:tipsterino/src/features/machine/domain/machine_round.dart';
import 'package:tipsterino/src/features/card_battle/domain/card_battle.dart';
import 'package:tipsterino/src/features/more_less/domain/more_less_game.dart';
import 'package:tipsterino/src/features/penalty/domain/penalty_duel.dart';
import 'package:tipsterino/src/features/teams/domain/team_match.dart';

enum GameKind {
  challenge,
  machine,
  team,
  cup,
  penalty,
  moreLess,
  cardBattle,
  footballQuiz,
}

/// A game of any kind as the Play tab and the home screen need it.
sealed class PlayGame {
  const PlayGame();

  GameKind get kind;

  /// Tips can be given until then.
  DateTime get closesAt;

  /// When it ended in any way. Null for an open one.
  DateTime? get closedAt;

  /// Whether the user has to tip.
  bool isWaitingAt(DateTime now);

  /// Whether it goes on without anything to do for the user.
  bool isRunningAt(DateTime now);

  /// Whether it was played to the end.
  bool get hasResult;

  static const _freshFor = Duration(days: 2);

  bool isFreshAt(DateTime now) {
    final closedAt = this.closedAt;
    return hasResult &&
        closedAt != null &&
        now.difference(closedAt) < _freshFor;
  }
}

class ChallengeGame extends PlayGame {
  const ChallengeGame(this.challenge);

  final Challenge challenge;

  @override
  GameKind get kind => GameKind.challenge;

  @override
  DateTime get closesAt => challenge.closesAt;

  @override
  DateTime? get closedAt => challenge.closedAt;

  @override
  bool isWaitingAt(DateTime now) => challenge.needsAnswerAt(now);

  @override
  bool isRunningAt(DateTime now) => switch (challenge.status) {
    ChallengeStatus.invited =>
      challenge.isChallenger && challenge.canTipAt(now),
    ChallengeStatus.accepted => true,
    _ => false,
  };

  @override
  bool get hasResult => challenge.status == ChallengeStatus.finished;
}

class MachineGame extends PlayGame {
  const MachineGame(this.round, {required this.isWeekly});

  final MachineRound round;

  /// False for one on matches that the user chose.
  final bool isWeekly;

  @override
  GameKind get kind => GameKind.machine;

  @override
  DateTime get closesAt => round.closesAt;

  @override
  DateTime? get closedAt => round.closedAt;

  @override
  bool isWaitingAt(DateTime now) => !round.hasTipped && round.isOpenAt(now);

  @override
  bool isRunningAt(DateTime now) => round.hasTipped && !round.isFinished;

  @override
  bool get hasResult => round.isFinished && round.hasTipped;
}

/// The match of this week.
class TeamGame extends PlayGame {
  const TeamGame(this.match);

  final TeamMatch match;

  @override
  GameKind get kind => GameKind.team;

  @override
  DateTime get closesAt => match.closesAt;

  @override
  DateTime? get closedAt => match.closedAt;

  @override
  bool isWaitingAt(DateTime now) => match.canTipAt(now) && !match.iTipped;

  /// The team plays without the user too.
  @override
  bool isRunningAt(DateTime now) => match.result == null && !isWaitingAt(now);

  @override
  bool get hasResult => match.result != null;
}

/// A cup that the user plays in.
class CupGame extends PlayGame {
  const CupGame(this.cup);

  final Cup cup;

  @override
  GameKind get kind => GameKind.cup;

  /// Of the round to tip in, otherwise of the last one.
  @override
  DateTime get closesAt =>
      cup.rounds
          .where((round) => !round.hasTipped && !round.isFinished)
          .firstOrNull
          ?.closesAt ??
      cup.rounds.lastOrNull?.closesAt ??
      cup.createdAt;

  @override
  DateTime? get closedAt => cup.closedAt;

  @override
  bool isWaitingAt(DateTime now) => cup.waitingRoundAt(now) != null;

  @override
  bool isRunningAt(DateTime now) => !cup.isFinished && !isWaitingAt(now);

  @override
  bool get hasResult => cup.isFinished;
}

/// A penalty duel. The result of one that both saw at once is no news, only that
/// of one that was sent.
class PenaltyGame extends PlayGame {
  const PenaltyGame(this.duel);

  final PenaltyDuel duel;

  @override
  GameKind get kind => GameKind.penalty;

  @override
  DateTime get closesAt => duel.expiresAt;

  @override
  DateTime? get closedAt => duel.closedAt;

  @override
  bool isWaitingAt(DateTime now) => duel.isWaitingAt(now);

  @override
  bool isRunningAt(DateTime now) =>
      duel.isOpen && now.isBefore(duel.expiresAt) && !duel.isWaitingAt(now);

  @override
  bool get hasResult =>
      duel.mode == PenaltyMode.sent && duel.status == PenaltyStatus.finished;
}

/// A quiz of piles. As with a penalty duel, the result of one that everybody saw at once
/// is no news.
class MoreLessPlayGame extends PlayGame {
  const MoreLessPlayGame(this.game);

  final MoreLessGame game;

  @override
  GameKind get kind => GameKind.moreLess;

  @override
  DateTime get closesAt => game.expiresAt;

  @override
  DateTime? get closedAt => game.closedAt;

  @override
  bool isWaitingAt(DateTime now) => game.isWaitingAt(now);

  @override
  bool isRunningAt(DateTime now) =>
      game.isOpen && now.isBefore(game.expiresAt) && !game.isWaitingAt(now);

  @override
  bool get hasResult =>
      !game.isMachine &&
      game.status == MoreLessStatus.finished &&
      // Somebody played alone.
      (!game.isLive || game.others.any((other) => !other.isHere));
}

/// A game of football cards. The result of one that both saw at once is no news.
class CardPlayGame extends PlayGame {
  const CardPlayGame(this.battle);

  final CardBattle battle;

  @override
  GameKind get kind => GameKind.cardBattle;

  @override
  DateTime get closesAt =>
      battle.expiresAt ?? battle.closedAt ?? battle.createdAt;

  @override
  DateTime? get closedAt => battle.closedAt;

  @override
  bool isWaitingAt(DateTime now) => battle.isWaitingAt(now);

  @override
  bool isRunningAt(DateTime now) =>
      battle.isOpen && now.isBefore(closesAt) && !battle.isWaitingAt(now);

  @override
  bool get hasResult =>
      !battle.isMachine &&
      !battle.isLive &&
      battle.status == CardBattleStatus.finished;
}

class FootballQuizPlayGame extends PlayGame {
  const FootballQuizPlayGame(this.game);

  final FootballQuizGame game;

  @override
  GameKind get kind => GameKind.footballQuiz;

  @override
  DateTime get closesAt => game.expiresAt;

  @override
  DateTime? get closedAt => game.closedAt;

  @override
  bool isWaitingAt(DateTime now) => game.needsAction && now.isBefore(closesAt);

  @override
  bool isRunningAt(DateTime now) =>
      game.isOpen && game.me.status == 'done' && now.isBefore(closesAt);

  @override
  bool get hasResult =>
      !game.isMachine && game.isFinished && game.me.score != null;
}
