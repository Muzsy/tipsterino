import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/match.dart';
import '../../domain/matches_filter.dart';
import '../state/league_table_providers.dart';
import '../state/matches_providers.dart';
import '../widgets/match_rows.dart';
import '../widgets/matches_filter_bar.dart';

/// Matches of the next 7 days, grouped by day and league.
class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key});

  /// From this width the slip is open beside the matches.
  static const _slipBesideWidth = 960.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final matches = ref.watch(upcomingMatchesProvider);
    final filter = ref.watch(matchesFilterProvider).valueOrNull;

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasSlipBeside = constraints.maxWidth >= _slipBesideWidth;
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
              const NotificationsBell(),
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
                  data: (matches) {
                    final list = _MatchList(matches: matches, filter: filter);
                    if (!hasSlipBeside) return list;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: list),
                        const SizedBox(width: 380, child: _SlipBeside()),
                      ],
                    );
                  },
                ),
          bottomNavigationBar: hasSlipBeside ? null : const BetSlipBar(),
        );
      },
    );
  }
}

class _SlipBeside extends ConsumerWidget {
  const _SlipBeside();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final slip = ref.watch(betSlipProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 16),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
              child: SectionTitle(
                loc.bet_slip_title,
                actionLabel: slip.picks.isEmpty ? null : loc.bet_slip_clear,
                onAction: slip.isLocked
                    ? null
                    : ref.read(betSlipProvider.notifier).clear,
              ),
            ),
            if (slip.picks.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(loc.bet_slip_empty),
              )
            else
              Flexible(child: BetSlipForm(slip, isCompact: true)),
          ],
        ),
      ),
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
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = MatchRow.columnsFor(constraints.maxWidth);
                      final rows = [
                        for (final group in _groups(visible))
                          for (final (index, matches) in MatchRow.split(
                            group,
                            columns,
                          ).indexed)
                            (isFirst: index == 0, matches: matches),
                      ];
                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                        itemCount: rows.length + 1,
                        itemBuilder: (context, index) {
                          if (index == rows.length) return const _MarketNote();
                          final row = rows[index];
                          final match = row.matches.first;
                          final isNewDay =
                              index == 0 ||
                              rows[index - 1].matches.first.localDay !=
                                  match.localDay;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isNewDay) _DayTitle(match.localDay),
                              if (row.isFirst)
                                _LeagueTitle(match.leagueId, match.leagueName),
                              MatchRow(
                                matches: row.matches,
                                columns: columns,
                                now: now,
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// Matches of the same day and league, in the order of [sorted].
List<List<Match>> _groups(List<Match> sorted) {
  final groups = <List<Match>>[];
  for (final match in sorted) {
    final last = groups.lastOrNull?.first;
    if (last?.localDay == match.localDay && last?.leagueId == match.leagueId) {
      groups.last.add(match);
    } else {
      groups.add([match]);
    }
  }
  return groups;
}

class _DayTitle extends StatelessWidget {
  const _DayTitle(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
      child: Text(
        AppLocalizations.of(context)!.fullDay(day),
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}

class _LeagueTitle extends ConsumerWidget {
  const _LeagueTitle(this.id, this.name);

  final int id;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              name,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (ref.watch(matchDataEnabledProvider))
            TextButton(
              onPressed: () => context.goNamed(
                'league',
                pathParameters: {'leagueId': '$id'},
              ),
              child: Text(AppLocalizations.of(context)!.league_table),
            ),
        ],
      ),
    );
  }
}

class _MarketNote extends StatelessWidget {
  const _MarketNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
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
