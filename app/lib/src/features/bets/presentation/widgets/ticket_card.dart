import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/ticket.dart';
import '../bet_labels.dart';
import 'label_value_row.dart';

/// A ticket in the list. Tapping it opens the details.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.ticket, required this.now});

  final Ticket ticket;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final settledAt = ticket.settledAt;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.goNamed('ticket', pathParameters: {'ticketId': ticket.id}),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      loc.ticket_tips_count(ticket.tips.length),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TicketStatusLabel(ticket.status),
                ],
              ),
              const SizedBox(height: 4),
              LabelValueRow(loc.bet_slip_stake, loc.coins(ticket.stake)),
              LabelValueRow(
                loc.bet_slip_total_odds,
                loc.odds(ticket.totalOdds),
              ),
              TicketPayoutRow(ticket),
              const SizedBox(height: 4),
              Text(
                settledAt == null
                    ? loc.countdown(ticket.nextKickoffAt, now)
                    : loc.ticket_settled_at(loc.dateTime(settledAt)),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Expected winnings of an open ticket, the credited amount of a settled one.
class TicketPayoutRow extends StatelessWidget {
  const TicketPayoutRow(this.ticket, {super.key});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final payout = ticket.payout;
    return LabelValueRow(
      payout == null
          ? loc.ticket_expected_payout
          : ticket.status == TicketStatus.refunded
          ? loc.wallet_type_refund
          : loc.ticket_payout,
      loc.coins(payout ?? ticket.potentialPayout),
      isStrong: true,
    );
  }
}

class TicketStatusLabel extends StatelessWidget {
  const TicketStatusLabel(this.status, {super.key});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Text(
      AppLocalizations.of(context)!.ticketStatus(status),
      style: theme.textTheme.labelLarge?.copyWith(
        color: switch (status) {
          TicketStatus.won => AppSkin.of(context).palette.success,
          TicketStatus.lost => colors.error,
          _ => colors.onSurfaceVariant,
        },
      ),
    );
  }
}
