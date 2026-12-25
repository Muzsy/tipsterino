import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';

import '../../domain/match.dart';
import '../../domain/matches_filter.dart';
import '../state/matches_providers.dart';
import '../widgets/match_card.dart';
import '../widgets/matches_filter_bar.dart';

/// Matches of the next 7 days, grouped by day and league.
class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final matches = ref.watch(upcomingMatchesProvider);
    final filter = ref.watch(matchesFilterProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.matchesTab),
        actions: [
          if (filter != null && filter.isActive)
            IconButton(
              icon: const Icon(Icons.filter_alt_off),
              tooltip: loc.matches_filter_clear,
              onPressed: () => _clearFilter(ref),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: loc.matches_refresh,
            onPressed: () => ref.invalidate(upcomingMatchesProvider),
          ),
        ],
      ),
      body: filter == null
          ? const _Loading()
          : matches.when(
              // A repeat after a failure shows the spinner, a refresh keeps the
              // list on screen.
              skipLoadingOnRefresh: !matches.hasError,
              loading: () => const _Loading(),
              error: (_, _) => _Message(
                text: loc.matches_load_error,
                actionLabel: loc.matches_retry,
                onAction: () => ref.invalidate(upcomingMatchesProvider),
              ),
              data: (matches) => _MatchList(matches: matches, filter: filter),
            ),
      bottomNavigationBar: const BetSlipBar(),
    );
  }
}

void _clearFilter(WidgetRef ref) =>
    ref.read(matchesFilterProvider.notifier).set(const MatchesFilter());

Future<void> _refresh(WidgetRef ref) async {
  try {
    ref.invalidate(upcomingMatchesProvider);
    await ref.read(upcomingMatchesProvider.future);
  } catch (_) {
    // The screen shows the failure from the provider's state.
  }
}

class _MatchList extends ConsumerWidget {
  const _MatchList({required this.matches, required this.filter});

  final List<Match> matches;
  final MatchesFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final visible = matches.where(filter.matches).toList()
      ..sort((a, b) {
        final byDay = a.localDay.compareTo(b.localDay);
        if (byDay != 0) return byDay;
        final byLeague = a.leagueSortOrder.compareTo(b.leagueSortOrder);
        if (byLeague != 0) return byLeague;
        final byLeagueId = a.leagueId.compareTo(b.leagueId);
        if (byLeagueId != 0) return byLeagueId;
        return a.kickoffAt.compareTo(b.kickoffAt);
      });

    return Column(
      children: [
        MatchesFilterBar(matches: matches, filter: filter),
        Expanded(
          child: visible.isEmpty
              ? filter.isActive
                    ? _Message(
                        text: loc.matches_empty_filtered,
                        actionLabel: loc.matches_filter_clear,
                        onAction: () => _clearFilter(ref),
                      )
                    : _Message(text: loc.matches_empty)
              : RefreshIndicator(
                  onRefresh: () => _refresh(ref),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: visible.length + 1,
                    itemBuilder: (context, index) {
                      if (index == visible.length) return const _MarketNote();
                      return _MatchEntry(
                        match: visible[index],
                        previous: index == 0 ? null : visible[index - 1],
                        now: now,
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// A card, with the day and league headings when it starts a new group.
class _MatchEntry extends StatelessWidget {
  const _MatchEntry({
    required this.match,
    required this.previous,
    required this.now,
  });

  final Match match;
  final Match? previous;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isNewDay = previous?.localDay != match.localDay;
    final isNewLeague = isNewDay || previous?.leagueId != match.leagueId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isNewDay)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              DateFormat.MMMMEEEEd(loc.localeName).format(match.localDay),
              style: theme.textTheme.titleLarge,
            ),
          ),
        if (isNewLeague)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              match.leagueName,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        MatchCard(key: ValueKey(match.id), match: match, now: now),
      ],
    );
  }
}

class _MarketNote extends StatelessWidget {
  const _MarketNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Text(
        AppLocalizations.of(context)!.matches_market_note,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (actionLabel != null)
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
