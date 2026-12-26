import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../domain/team_match.dart';

extension TeamLabels on AppLocalizations {
  String teamOpponent(TeamMatch match) => switch (match.opponentKind) {
    TeamOpponentKind.team => match.opponentName ?? teams_opponent_ended,
    TeamOpponentKind.field => teams_opponent_field,
    TeamOpponentKind.favourites => teams_opponent_favourites,
  };

  String teamScore(TeamMatch match) =>
      challenges_score(odds(match.myPoints), odds(match.theirPoints));

  /// How the match stands for the user.
  String teamStatus(TeamMatch match, DateTime now) => switch (match.result) {
    TeamResult.won =>
      match.iTipped && match.winXp > 0
          ? teams_status_won_xp(match.winXp)
          : teams_status_won,
    TeamResult.lost => teams_status_lost,
    TeamResult.draw => teams_status_draw,
    null when !match.isOpenAt(now) => teams_status_running(match.undecided),
    null when !match.canTip => teams_status_next_round,
    null when match.iTipped => teams_status_tipped(dateTime(match.closesAt)),
    null => teams_status_open(dateTime(match.closesAt)),
  };

  String teamRefusal(String reason) => switch (reason) {
    'invalid_name' => teams_error_name,
    'in_team' => teams_error_in_team,
    'rate_limited' => teams_error_rate_limited,
    'closed' => teams_error_closed,
    'next_round' => teams_status_next_round,
    'full' => teams_error_full,
    'invalid' => invites_invalid,
    _ => unknown_error_try_again,
  };

  String teamResultLetter(TeamResult result) => switch (result) {
    TeamResult.won => teams_letter_won,
    TeamResult.lost => teams_letter_lost,
    TeamResult.draw => teams_letter_draw,
  };
}
