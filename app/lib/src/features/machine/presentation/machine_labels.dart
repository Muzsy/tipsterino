import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../domain/machine_round.dart';

extension MachineLabels on AppLocalizations {
  String machineScore(MachineRound round) =>
      challenges_score(odds(round.myPoints), odds(round.machinePoints));

  /// Why the game was not started, in the words of the challenges.
  String machineRefusal(MachineGameRefused refusal) => switch (refusal) {
    MachineGameRefused(reason: 'wrong_match_count', :final min?, :final max?) =>
      challenges_error_count(min, max),
    MachineGameRefused(reason: 'too_many_games', :final limit?) =>
      machine_error_limit(limit),
    MachineGameRefused(reason: 'matches_unavailable') =>
      challenges_error_unavailable,
    _ => challenges_error_generic,
  };

  /// How the round stands for the user. A result names the machine, so nothing
  /// else has to.
  String machineStatus(MachineRound round, DateTime now) =>
      switch (round.result) {
        ChallengeResult.won =>
          round.winXp > 0
              ? machine_status_won_xp(round.winXp)
              : machine_status_won,
        ChallengeResult.lost => machine_status_lost,
        ChallengeResult.draw => machine_status_draw,
        null when round.isOpenAt(now) =>
          round.hasTipped
              ? teams_status_tipped(dateTime(round.closesAt))
              : teams_status_open(dateTime(round.closesAt)),
        null when !round.hasTipped => machine_status_missed,
        null => teams_status_running(round.undecided),
      };
}
