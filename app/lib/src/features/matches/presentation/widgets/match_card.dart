import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../../domain/match.dart';

/// One match with its 1X2 odds. Tapping an odds button edits the bet slip.
class MatchCard extends ConsumerWidget {
  const MatchCard({super.key, required this.match, required this.now});

  final Match match;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final availability = match.availabilityAt(now);
    final odds = match.odds;

    final status = switch (availability) {
      MatchAvailability.closed => loc.matches_betting_closed,
      MatchAvailability.staleOdds => loc.matches_odds_stale,
      MatchAvailability.open || MatchAvailability.noOdds => null,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    match.leagueName,
                    style: muted,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (status != null) Text(status, style: muted),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(child: _Team(match.homeTeam)),
                Text(
                  DateFormat.Hm(
                    loc.localeName,
                  ).format(match.kickoffAt.toLocal()),
                  style: theme.textTheme.titleLarge,
                ),
                Expanded(child: _Team(match.awayTeam)),
              ],
            ),
            const SizedBox(height: 12),
            if (odds == null)
              Text(loc.matches_no_odds, style: muted)
            else ...[
              Row(
                spacing: 8,
                children: [
                  for (final (outcome, label, price) in [
                    (BetOutcome.home, '1', odds.home),
                    (BetOutcome.draw, 'X', odds.draw),
                    (BetOutcome.away, '2', odds.away),
                  ])
                    Expanded(
                      child: _OddsButton(
                        label: label,
                        pick: BetPick(
                          fixtureId: match.id,
                          outcome: outcome,
                          odds: price,
                          homeTeam: match.homeTeam,
                          awayTeam: match.awayTeam,
                          kickoffAt: match.kickoffAt,
                          bettingClosesAt: match.bettingClosesAt,
                        ),
                        isEnabled: availability == MatchAvailability.open,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                loc.matches_odds_updated(
                  DateFormat.MMMd(
                    loc.localeName,
                  ).add_Hm().format(odds.updatedAt.toLocal()),
                ),
                style: muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Team extends StatelessWidget {
  const _Team(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      TeamPicture(name, height: AppSkin.of(context).style.teamHeight),
      Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
      ),
    ],
  );
}

class _OddsButton extends ConsumerWidget {
  const _OddsButton({
    required this.label,
    required this.pick,
    required this.isEnabled,
  });

  final String label;
  final BetPick pick;
  final bool isEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelected = ref.watch(
      betSlipProvider.select(
        (slip) => slip.picks[pick.fixtureId]?.outcome == pick.outcome,
      ),
    );
    final price = NumberFormat(
      '0.00',
      AppLocalizations.of(context)!.localeName,
    ).format(pick.odds);
    // Null while unknown; the server checks the limit again.
    final maxPicks = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['ticket_max_tips'],
      ),
    );
    final onPressed = isEnabled
        ? () => _toggle(context, ref, maxPicks: maxPicks)
        : null;
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.apply(
            color: isSelected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(price),
      ],
    );
    const style = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    );

    return Semantics(
      selected: isSelected,
      child: isSelected
          ? FilledButton(onPressed: onPressed, style: style, child: child)
          : OutlinedButton(onPressed: onPressed, style: style, child: child),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref, {
    required int? maxPicks,
  }) async {
    final change = await ref
        .read(betSlipProvider.notifier)
        .toggle(pick, maxPicks: maxPicks);
    if (!context.mounted) return;
    final loc = AppLocalizations.of(context)!;
    final message = switch (change) {
      BetSlipChange.done => null,
      BetSlipChange.full => loc.bet_slip_full(maxPicks!),
      BetSlipChange.locked => loc.bet_slip_locked,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
