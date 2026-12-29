import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/bet_pick.dart';
import '../domain/ticket.dart';

/// Texts shared by the slip and the ticket screens.
extension BetLabels on AppLocalizations {
  String odds(double value) =>
      NumberFormat('#,##0.00', localeName).format(value);

  String number(int value) =>
      NumberFormat.decimalPattern(localeName).format(value);

  String coins(int amount) => wallet_amount(number(amount));

  String outcome(BetOutcome outcome) => switch (outcome) {
    BetOutcome.home => bet_outcome_home,
    BetOutcome.draw => bet_outcome_draw,
    BetOutcome.away => bet_outcome_away,
  };

  String ticketStatus(TicketStatus status) => switch (status) {
    TicketStatus.open => ticket_status_open,
    TicketStatus.won => ticket_status_won,
    TicketStatus.lost => ticket_status_lost,
    TicketStatus.refunded => ticket_status_refunded,
    TicketStatus.unknown => ticket_status_unknown,
  };

  /// Expected winnings of an open ticket, the credited amount of a settled one.
  String ticketPayoutLabel(Ticket ticket) => ticket.payout == null
      ? ticket_expected_payout
      : ticket.status == TicketStatus.refunded
      ? wallet_type_refund
      : ticket_payout;

  String tipStatus(TipStatus status) => switch (status) {
    TipStatus.open => tip_status_open,
    TipStatus.won => tip_status_won,
    TipStatus.lost => tip_status_lost,
    TipStatus.voided => tip_status_void,
    TipStatus.unknown => ticket_status_unknown,
  };

  /// Time left until the next match, or that a result is due.
  String countdown(DateTime kickoffAt, DateTime now) {
    final left = kickoffAt.difference(now);
    if (left <= Duration.zero) return ticket_waiting_for_result;
    if (left.inDays > 0) {
      return ticket_starts_in_days(left.inDays, left.inHours % 24);
    }
    if (left.inHours > 0) {
      return ticket_starts_in_hours(left.inHours, left.inMinutes % 60);
    }
    // Rounded up, so the last minute does not read as zero.
    return ticket_starts_in_minutes((left.inSeconds / 60).ceil());
  }
}
