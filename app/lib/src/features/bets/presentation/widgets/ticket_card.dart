import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/ticket.dart';
import '../bet_labels.dart';
import 'ticket_paper.dart';

/// A ticket in the list. Tapping it opens the details.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.ticket, required this.now});

  final Ticket ticket;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final settledAt = ticket.settledAt;
    final won = ticket.tips.where((tip) => tip.status == TipStatus.won).length;

    return TicketPaper(
      ticket: ticket,
      onTap: () =>
          context.goNamed('ticket', pathParameters: {'ticketId': ticket.id}),
      header: TicketTeams(ticket),
      parts: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 20,
              runSpacing: 4,
              children: [
                TicketNumbers(ticket),
                TicketFigure(
                  label: loc.ticketPayoutLabel(ticket),
                  value: loc.coins(ticket.payout ?? ticket.potentialPayout),
                  style: textTheme.titleLarge?.copyWith(
                    color: ticket.status == TicketStatus.won
                        ? AppSkin.of(context).palette.success
                        : null,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                if (won > 0 && ticket.status == TicketStatus.open)
                  Text(loc.ticket_tips_won(won), style: textTheme.bodySmall),
                if (won > 0 && ticket.status == TicketStatus.lost)
                  Text(
                    loc.ticket_tips_won_of(won, ticket.tips.length),
                    style: textTheme.bodySmall,
                  ),
                Text(
                  settledAt == null
                      ? loc.countdown(ticket.nextKickoffAt, now)
                      : loc.ticket_settled_at(loc.dateTime(settledAt)),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// The stake and the total odds.
class TicketNumbers extends StatelessWidget {
  const TicketNumbers(this.ticket, {super.key});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 20,
      runSpacing: 4,
      children: [
        TicketFigure(
          label: loc.bet_slip_stake,
          value: loc.number(ticket.stake),
          semanticsValue: loc.coins(ticket.stake),
        ),
        TicketFigure(
          label: loc.bet_slip_total_odds,
          value: loc.odds(ticket.totalOdds),
        ),
      ],
    );
  }
}

/// A number under its name.
class TicketFigure extends StatelessWidget {
  const TicketFigure({
    super.key,
    required this.label,
    required this.value,
    this.semanticsValue,
    this.style,
  });

  final String label;
  final String value;
  final String? semanticsValue;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.bodySmall),
        Text(
          value,
          semanticsLabel: semanticsValue,
          style: style ?? textTheme.titleMedium,
        ),
      ],
    );
  }
}
