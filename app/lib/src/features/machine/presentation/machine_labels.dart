import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../domain/machine_round.dart';

extension MachineLabels on AppLocalizations {
  String machineScore(MachineRound round) =>
      challenges_score(odds(round.myPoints), odds(round.machinePoints));

  /// How the round stands for the user.
  String machineStatus(MachineRound round, DateTime now) =>
      switch (round.result) {
        ChallengeResult.won =>
          round.winXp > 0
              ? machine_status_won_xp(round.winXp)
              : challenges_status_won,
        ChallengeResult.lost => machine_status_lost,
        ChallengeResult.draw => challenges_status_draw,
        null when round.isOpenAt(now) =>
          round.hasTipped
              ? teams_status_tipped(dateTime(round.closesAt))
              : teams_status_open(dateTime(round.closesAt)),
        null when !round.hasTipped => machine_status_missed,
        null => teams_status_running(round.undecided),
      };
}
