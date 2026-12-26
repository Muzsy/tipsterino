import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/bets.dart';

import '../../domain/match.dart';
import 'match_frame.dart';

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
    final selected = ref.watch(
      betSlipProvider.select((slip) => slip.picks[match.id]?.outcome),
    );
    // Null while unknown; the server checks the limit again.
    final maxPicks = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['ticket_max_tips'],
      ),
    );

    return MatchFrame(
      leagueName: match.leagueName,
      status: switch (availability) {
        MatchAvailability.closed => loc.matches_betting_closed,
        MatchAvailability.staleOdds => loc.matches_odds_stale,
        MatchAvailability.open || MatchAvailability.noOdds => null,
      },
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      center: DateFormat.Hm(loc.localeName).format(match.kickoffAt.toLocal()),
      child: odds == null
          ? Text(loc.matches_no_odds, style: muted)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                OutcomeButtons(
                  odds: odds.of,
                  selected: selected,
                  onSelected: availability == MatchAvailability.open
                      ? (outcome) => _toggle(
                          context,
                          ref,
                          outcome,
                          odds.of(outcome),
                          maxPicks: maxPicks,
                        )
                      : null,
                ),
                Text(
                  loc.matches_odds_updated(
                    DateFormat.MMMd(
                      loc.localeName,
                    ).add_Hm().format(odds.updatedAt.toLocal()),
                  ),
                  style: muted,
                ),
              ],
            ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    BetOutcome outcome,
    double odds, {
    required int? maxPicks,
  }) async {
    final pick = BetPick(
      fixtureId: match.id,
      outcome: outcome,
      odds: odds,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      kickoffAt: match.kickoffAt,
      bettingClosesAt: match.bettingClosesAt,
    );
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
