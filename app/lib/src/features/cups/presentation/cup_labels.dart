import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../domain/cup.dart';

extension CupLabels on AppLocalizations {
  /// "2nd week" or "3rd day".
  String cupRound(Cup cup, int number) => cup.rhythm == CupRhythm.day
      ? cups_round_day(number)
      : cups_round_week(number);

  /// How long a cup lasts.
  String cupLength(CupRhythm rhythm, int length) => rhythm == CupRhythm.day
      ? cups_length_days(length)
      : cups_length_weeks(length);

  /// What the players do, for somebody who has not joined yet.
  String cupPlan(Cup cup) => cup.rhythm == CupRhythm.day
      ? cups_plan_day(cup.length, cup.matchesPerRound)
      : cups_plan_week(cup.length, cup.matchesPerRound);

  /// How the cup stands for the user.
  String cupStatus(Cup cup, DateTime now) {
    if (cup.isFinished) {
      return switch (cup.winners) {
        [] => cups_status_no_winner,
        [CupPlayer(isMe: true)] => cups_status_won,
        final winners => cups_status_winner(cupNames(winners)),
      };
    }
    if (cup.rounds.isEmpty) {
      return cup.missingPlayers > 0
          ? cups_status_missing(cup.missingPlayers)
          : cup.rhythm == CupRhythm.day
          ? cups_status_ready_day
          : cups_status_ready_week;
    }
    if (cup.waitingRoundAt(now) case final round?) {
      return cups_status_open(
        cupRound(cup, round.number),
        dateTime(round.closesAt),
      );
    }
    if (cup.openRoundsAt(now).firstOrNull case final round?) {
      return teams_status_tipped(dateTime(round.closesAt));
    }
    final last = cup.rounds.last;
    return last.isFinished
        ? cups_status_next
        : cups_status_running(cupRound(cup, last.number));
  }

  String cupNames(List<CupPlayer> players) => players
      .map((player) => player.profile?.nickname ?? teams_hidden_member)
      .join(', ');

  /// Why the server refused something, by its code.
  String cupRefusal(String? code) => switch (code) {
    'invalid_name' => teams_error_name,
    'members_only' => cups_members_only,
    'too_many_cups' => cups_error_too_many,
    'full' => cups_error_full,
    'closed' => cups_error_closed,
    'invalid' || 'not_found' => cups_not_found,
    'unavailable' => cups_error_unavailable,
    'rate_limited' => teams_error_rate_limited,
    _ => unknown_error_try_again,
  };
}
