import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/matches/presentation/state/league_table_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../../domain/ticket.dart';
import '../bet_labels.dart';
import '../state/tickets_providers.dart';
import '../widgets/label_value_row.dart';
import '../widgets/message_view.dart';
import '../widgets/ticket_card.dart';

/// Details of a submitted ticket.
class TicketScreen extends ConsumerWidget {
  const TicketScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final ticket = ref.watch(ticketProvider(ticketId));

    return ReadsEvents(
      isShown: (event) => event.ticketId == ticketId,
      child: Scaffold(
        appBar: AppBar(title: Text(loc.ticket_title)),
        body: ticket.when(
          // A repeat after a failure shows the spinner, a refresh keeps the
          // ticket on screen.
          skipLoadingOnRefresh: !ticket.hasError,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => MessageView(
            text: loc.ticket_load_error,
            actionLabel: loc.matches_retry,
            onAction: () => ref.invalidate(ticketProvider(ticketId)),
          ),
          data: (ticket) => ticket == null
              ? MessageView(text: loc.ticket_not_found)
              : RefreshIndicator(
                  onRefresh: () async {
                    try {
                      ref
                        ..invalidate(ticketProvider(ticketId))
                        ..invalidate(ticketRescueProvider(ticketId));
                      await ref.read(ticketProvider(ticketId).future);
                    } catch (_) {
                      // The screen shows the failure from the provider's state.
                    }
                  },
                  child: _TicketDetails(ticket),
                ),
        ),
      ),
    );
  }
}

class _TicketDetails extends ConsumerWidget {
  const _TicketDetails(this.ticket);

  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final settledAt = ticket.settledAt;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                loc.ticket_tips_count(ticket.tips.length),
                style: textTheme.titleLarge,
              ),
            ),
            TicketStatusLabel(ticket.status),
          ],
        ),
        const SizedBox(height: 8),
        LabelValueRow(loc.bet_slip_stake, loc.coins(ticket.stake)),
        LabelValueRow(loc.bet_slip_total_odds, loc.odds(ticket.totalOdds)),
        TicketPayoutRow(ticket),
        if (ticket.status == TicketStatus.lost) TicketRescueCard(ticket.id),
        const Divider(),
        for (final tip in ticket.tips) _TipTile(tip, now: now),
        const Divider(),
        LabelValueRow(loc.ticket_created_at, loc.dateTime(ticket.createdAt)),
        if (settledAt != null)
          Text(loc.ticket_settled_at(loc.dateTime(settledAt))),
        const SizedBox(height: 8),
        SelectableText(loc.ticket_id(ticket.id), style: textTheme.bodySmall),
        const SizedBox(height: 8),
        Text(loc.matches_market_note, style: textTheme.bodySmall),
      ],
    );
  }
}

class _TipTile extends ConsumerWidget {
  const _TipTile(this.tip, {required this.now});

  final TicketTip tip;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final TicketTip(:homeGoals, :awayGoals) = tip;
    final isWaiting =
        tip.status == TipStatus.open && !now.isBefore(tip.kickoffAt);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: ref.watch(matchDataEnabledProvider)
          ? () => openMatch(context, tip.fixtureId)
          : null,
      leading: TeamPairPicture(homeTeam: tip.homeTeam, awayTeam: tip.awayTeam),
      title: Text('${tip.homeTeam} – ${tip.awayTeam}'),
      subtitle: Text(
        [
          '${tip.leagueName} · ${loc.dateTime(tip.kickoffAt)}',
          loc.bet_pick_choice(switch (tip.outcome) {
            final outcome? => loc.outcome(outcome),
            null => loc.ticket_status_unknown,
          }),
          if (homeGoals != null && awayGoals != null)
            loc.ticket_tip_result(homeGoals, awayGoals),
        ].join('\n'),
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(loc.odds(tip.odds), style: theme.textTheme.titleMedium),
          Text(
            isWaiting
                ? loc.ticket_waiting_for_result
                : loc.tipStatus(tip.status),
            style: theme.textTheme.labelMedium?.copyWith(
              color: switch (tip.status) {
                TipStatus.won => AppSkin.of(context).palette.success,
                TipStatus.lost => colors.error,
                _ => colors.onSurfaceVariant,
              },
            ),
          ),
        ],
      ),
    );
  }
}
