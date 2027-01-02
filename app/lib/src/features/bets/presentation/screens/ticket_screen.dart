import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/events/presentation/widgets/reads_events.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/league_table_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';
import 'package:tipsterino/src/shared/widgets/paper_rain.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../../domain/bet_pick.dart';
import '../../domain/ticket.dart';
import '../bet_labels.dart';
import '../state/bet_slip_provider.dart';
import '../state/tickets_providers.dart';
import '../widgets/message_view.dart';
import '../widgets/ticket_card.dart';
import '../widgets/ticket_paper.dart';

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
          error: (_, _) => MessageView.error(
            text: loc.ticket_load_error,
            onRetry: () => ref.invalidate(ticketProvider(ticketId)),
          ),
          data: (ticket) => ticket == null
              ? MessageView(
                  scene: MessageScene.ticket,
                  text: loc.ticket_not_found,
                )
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
    final isWon = ticket.status == TicketStatus.won;
    final color = ticketColors(context, ticket.status).text;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        TicketPaper(
          ticket: ticket,
          cover: isWon ? const PaperRain() : null,
          header: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.ticketPayoutLabel(ticket),
                      style: textTheme.bodyMedium?.copyWith(color: color),
                    ),
                    Text(
                      loc.coins(ticket.payout ?? ticket.potentialPayout),
                      style: textTheme.headlineSmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              if (ticket.status != TicketStatus.lost)
                PopIn(
                  child: SvgPicture.asset(
                    isWon
                        ? 'assets/reactions/party.svg'
                        : 'assets/play/coins.svg',
                    height: 56,
                    excludeFromSemantics: true,
                  ),
                ),
            ],
          ),
          parts: [
            Column(
              children: [
                for (final (index, tip) in ticket.tips.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  _TipTile(tip, now: now),
                ],
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 20,
                  runSpacing: 4,
                  children: [
                    TicketNumbers(ticket),
                    TicketFigure(
                      label: loc.ticket_created_at,
                      value: loc.dateTime(ticket.createdAt),
                    ),
                  ],
                ),
                if (settledAt != null)
                  Text(
                    loc.ticket_settled_at(loc.dateTime(settledAt)),
                    style: textTheme.bodySmall,
                  ),
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: SelectableText(
                        loc.ticket_id(ticket.id),
                        style: textTheme.bodySmall,
                      ),
                    ),
                    TicketBarcode(ticket.id),
                  ],
                ),
              ],
            ),
          ],
        ),
        if (ticket.status == TicketStatus.open)
          _TicketReuseCard(ticket: ticket, now: now),
        if (ticket.status == TicketStatus.lost) TicketRescueCard(ticket.id),
        const SizedBox(height: 8),
        Text(loc.matches_market_note, style: textTheme.bodySmall),
      ],
    );
  }
}

/// Actions to reuse the still-open tips of a submitted ticket elsewhere.
class _TicketReuseCard extends ConsumerStatefulWidget {
  const _TicketReuseCard({required this.ticket, required this.now});

  final Ticket ticket;
  final DateTime now;

  @override
  ConsumerState<_TicketReuseCard> createState() => _TicketReuseCardState();
}

class _TicketReuseCardState extends ConsumerState<_TicketReuseCard> {
  bool _isLoadingSlip = false;

  void _show(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _reloadToSlip(List<TicketTip> openTips) async {
    if (_isLoadingSlip) return;
    setState(() => _isLoadingSlip = true);
    try {
      final matches = await ref.read(upcomingMatchesProvider.future);
      if (!mounted) return;
      final now = ref.read(clockProvider).valueOrNull ?? DateTime.now();
      final byId = {
        for (final match in matches)
          if (match.availabilityAt(now) == MatchAvailability.open &&
              match.odds != null)
            match.id: match,
      };
      final maxTips = ref
          .read(appSettingsProvider)
          .valueOrNull?['ticket_max_tips'];
      final picks = <BetPick>[];
      for (final tip in openTips) {
        final outcome = tip.outcome;
        final match = byId[tip.fixtureId];
        if (outcome == null || match == null) continue;
        picks.add(
          BetPick(
            fixtureId: match.id,
            outcome: outcome,
            odds: match.odds!.of(outcome),
            homeTeam: match.homeTeam,
            awayTeam: match.awayTeam,
            kickoffAt: match.kickoffAt,
            bettingClosesAt: match.bettingClosesAt,
          ),
        );
      }
      final loc = AppLocalizations.of(context)!;
      if (picks.isEmpty) {
        _show(loc.ticket_reuse_no_open_matches);
        return;
      }
      final change = await ref
          .read(betSlipProvider.notifier)
          .addPicks(picks, maxPicks: maxTips);
      if (!mounted) return;
      if (change == BetSlipChange.locked) {
        _show(loc.bet_slip_locked);
        return;
      }
      if (change == BetSlipChange.full && maxTips != null) {
        _show(loc.bet_slip_full(maxTips));
      }
      context.goNamed('matches');
    } catch (error) {
      debugPrint('Reloading ticket tips to slip failed: $error');
      if (mounted) _show(AppLocalizations.of(context)!.ticket_reuse_load_error);
    } finally {
      if (mounted) setState(() => _isLoadingSlip = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    final betCloseMinutes = settings?['bet_close_minutes'] ?? 0;
    final closeOffset = Duration(minutes: betCloseMinutes);
    final openTips = [
      for (final tip in widget.ticket.tips)
        if (tip.status == TipStatus.open &&
            tip.outcome != null &&
            widget.now.isBefore(tip.kickoffAt.subtract(closeOffset)))
          tip,
    ];
    if (openTips.isEmpty) return const SizedBox.shrink();

    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final canChallenge = settings?['slip_challenge_enabled'] == 1;
    final canMachineGame =
        settings?['machine_enabled'] == 1 &&
        settings?['machine_games_enabled'] == 1;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(loc.ticket_reuse_title, style: theme.textTheme.titleMedium),
            if (canChallenge)
              FilledButton.icon(
                onPressed: () => context.pushNamed(
                  'newChallenge',
                  queryParameters: {'ticket': widget.ticket.id},
                ),
                icon: const Icon(Icons.sports_score),
                label: Text(loc.bet_slip_challenge),
              ),
            if (canMachineGame)
              OutlinedButton.icon(
                onPressed: () => context.pushNamed(
                  'newMachineGame',
                  queryParameters: {'ticket': widget.ticket.id},
                ),
                icon: const Icon(Icons.smart_toy_outlined),
                label: Text(loc.bet_slip_machine),
              ),
            OutlinedButton.icon(
              onPressed: _isLoadingSlip ? null : () => _reloadToSlip(openTips),
              icon: _isLoadingSlip
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.replay),
              label: Text(loc.ticket_reuse_to_slip),
            ),
          ],
        ),
      ),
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
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              TipMark(tip.status, size: 18),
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
        ],
      ),
    );
  }
}
