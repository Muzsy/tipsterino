import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';

import '../domain/penalty_duel.dart';

extension PenaltyLabels on AppLocalizations {
  String penaltyName(PenaltyDuel duel) =>
      duel.opponent?.nickname ?? penalty_machine;

  /// Names the opponent, so nothing else has to.
  String penaltyResult(PenaltyDuel duel) =>
      switch ((duel.result, duel.opponent?.nickname)) {
        (ChallengeResult.won, null) => machine_status_won,
        (ChallengeResult.lost, null) => machine_status_lost,
        (_, null) => machine_status_draw,
        (ChallengeResult.won, final name?) => challenges_result_won(name),
        (ChallengeResult.lost, final name?) => challenges_result_lost(name),
        (_, final name?) => challenges_result_draw(name),
      };

  /// How it stands, in the lists of the games.
  String penaltyStatus(PenaltyDuel duel, DateTime now) =>
      duel.status == PenaltyStatus.finished
      ? penaltyResult(duel)
      : duel.mode != PenaltyMode.machine && duel.isWaitingAt(now)
      ? duel.status == PenaltyStatus.playing && duel.mode == PenaltyMode.live
            ? penalty_status_open
            : penalty_status_waiting(timeLeft(duel.expiresAt.difference(now)))
      : duel.mode == PenaltyMode.machine
      ? penalty_status_open
      : penalty_status_sent(penaltyName(duel));

  String penaltyRefusal(PenaltyRefused refusal, {String? name}) =>
      switch (refusal) {
        PenaltyRefused(reason: 'too_many_games', :final limit?) =>
          penalty_error_limit(limit),
        PenaltyRefused(reason: 'already_open') => penalty_error_open,
        PenaltyRefused(reason: 'declined_today') => penalty_error_declined,
        PenaltyRefused(reason: 'not_friends') => challenges_error_not_friends,
        PenaltyRefused(reason: 'not_here') when name != null =>
          penalty_error_away(name),
        PenaltyRefused(reason: 'not_found' || 'closed') => penalty_not_found,
        _ => unknown_error_try_again,
      };
}

/// What is said during a duel.
extension PenaltyWords on AppLocalizations {
  /// What the user is in a turn. After five kicks each everything counts.
  String penaltyRole(PenaltyDuel duel, int turn, {required bool isMine}) {
    final role = isMine ? penalty_you_shoot : penalty_you_dive;
    return turn > 2 * PenaltyDuel.kicksPerSide ? '$role $penalty_sudden' : role;
  }

  /// What the opponent says before a kick.
  String penaltyTalk(
    PenaltyDuel duel,
    PenaltyTurn turn, {
    required bool isSent,
  }) {
    if (isSent) return penalty_say_choosing;
    if (!turn.isMine) {
      return switch (turn.hint) {
        final hint? => penalty_say_shoot(hint.name),
        null => penalty_say_nothing,
      };
    }
    final lines = duel.opponent == null
        ? [
            penalty_robot_1,
            penalty_robot_2,
            penalty_robot_3,
            penalty_robot_4,
            penalty_robot_5,
          ]
        : [
            penalty_say_1,
            penalty_say_2,
            penalty_say_3,
            penalty_say_4,
            penalty_say_5,
          ];
    return lines[turn.turn ~/ 2 % lines.length];
  }
}
