import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friends_button.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/league.dart';
import '../../domain/match.dart';
import '../../domain/matches_filter.dart';
import '../league_labels.dart';
import '../state/league_table_providers.dart';
import '../state/leagues_providers.dart';
import '../state/matches_providers.dart';
import '../widgets/match_rows.dart';
import '../widgets/matches_filter_bar.dart';

/// Matches of the next 7 days, grouped by day and league. The user's own leagues
/// are open, the others are one line each until tapped. The extra matches of a
/// short day are open below them.
class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key});

  /// From this width the slip is open beside the matches.
  static const _slipBesideWidth = 960.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final matches = ref.watch(upcomingMatchesProvider);
    final filter = ref.watch(matchesFilterProvider).valueOrNull;
    final split = ref.watch(leagueSplitProvider);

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
                onPressed: () => ref
                  ..invalidate(leaguesProvider)
                  ..invalidate(upcomingMatchesProvider),
              ),
              const FriendsButton(),
              const NotificationsBell(),
            ],
          ),
          body: filter == null || split == null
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
                    final list = _MatchList(
                      matches: matches,
                      filter: filter,
                      split: split,
                    );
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

class _MatchList extends ConsumerStatefulWidget {
  const _MatchList({
    required this.matches,
    required this.filter,
    required this.split,
  });

  final List<Match> matches;
  final MatchesFilter filter;
  final LeagueSplit split;

  @override
  ConsumerState<_MatchList> createState() => _MatchListState();
}

class _MatchListState extends ConsumerState<_MatchList> {
  /// Leagues of a day that the user opened or closed.
  final _isOpen = <(DateTime, int), bool>{};

  /// Everything below the filter, one widget for each line.
  List<Widget> _lines(
    AppLocalizations loc,
    List<Match> visible, {
    required int columns,
    required DateTime now,
  }) {
    final split = widget.split;
    // One chosen league is always open, wherever it belongs.
    final isOneLeague = widget.filter.leagueId != null;
    final byDay = <DateTime, List<Match>>{};
    for (final match in visible) {
      byDay.putIfAbsent(match.localDay, () => []).add(match);
    }

    var hasSpot = false;
    Widget spot(Widget row) {
      if (hasSpot) return row;
      hasSpot = true;
      return GuideTarget(spot: GuideSpot.match, child: row);
    }

    List<Widget> league(List<Match> matches, {required bool startsOpen}) {
      final first = matches.first;
      final key = (first.localDay, first.leagueId);
      final isOpen = _isOpen[key] ?? startsOpen;
      return [
        _LeagueHeader(
          key: ValueKey(key),
          league: split.leagues[first.leagueId],
          name: first.leagueName,
          leagueId: first.leagueId,
          matchCount: matches.length,
          isOpen: isOpen,
          onTap: () => setState(() => _isOpen[key] = !isOpen),
        ),
        if (isOpen)
          for (final row in MatchRow.split(matches, columns))
            spot(MatchRow(matches: row, columns: columns, now: now)),
      ];
    }

    return [
      for (final MapEntry(key: day, value: matches) in byDay.entries) ...[
        _DayTitle(day),
        if (isOneLeague)
          for (final group in _groups(matches))
            ...league(group, startsOpen: true)
        else if (split.split(matches) case (
          :final own,
          :final others,
          :final extra,
        )) ...[
          for (final group in _groups(own)) ...league(group, startsOpen: true),
          if (others.isNotEmpty) _PartTitle(loc.matches_other_leagues),
          for (final group in _groups(others))
            ...league(group, startsOpen: false),
          if (extra.isNotEmpty) _PartTitle(loc.matches_extra),
          for (final group in _groups(extra))
            ...league(group, startsOpen: true),
        ],
      ],
      const _MarketNote(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final filter = widget.filter;
    final visible = widget.matches.where(filter.matches).toList()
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
        MatchesFilterBar(matches: widget.matches, filter: filter),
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
                      final lines = _lines(
                        loc,
                        visible,
                        columns: MatchRow.columnsFor(constraints.maxWidth),
                        now: now,
                      );
                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                        itemCount: lines.length,
                        itemBuilder: (_, index) => lines[index],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// Matches of the same league, in the order of [sorted].
List<List<Match>> _groups(List<Match> sorted) {
  final groups = <List<Match>>[];
  for (final match in sorted) {
    if (groups.lastOrNull?.first.leagueId == match.leagueId) {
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

class _PartTitle extends StatelessWidget {
  const _PartTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// Line of a league. A tap shows or hides its matches of the day.
class _LeagueHeader extends ConsumerWidget {
  const _LeagueHeader({
    super.key,
    required this.league,
    required this.name,
    required this.leagueId,
    required this.matchCount,
    required this.isOpen,
    required this.onTap,
  });

  /// Null when the leagues could not be loaded.
  final League? league;
  final String name;
  final int leagueId;
  final int matchCount;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: skin.palette.muted,
    );
    final country = loc.country(league?.countryCode);
    // In the place of the number: open, the matches can be seen.
    final hasTable = isOpen && ref.watch(matchDataEnabledProvider);
    final radius = skin.controlRadius;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: isOpen ? Colors.transparent : skin.palette.raised,
        borderRadius: radius,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                expanded: isOpen,
                button: true,
                child: InkWell(
                  borderRadius: radius,
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: name,
                                style: theme.textTheme.titleSmall,
                                children: [
                                  if (country != null)
                                    TextSpan(text: '  $country', style: muted),
                                ],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!hasTable)
                            Text(loc.matches_count(matchCount), style: muted),
                          Icon(
                            isOpen ? Icons.expand_less : Icons.expand_more,
                            color: skin.palette.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (hasTable)
              TextButton(
                onPressed: () => context.goNamed(
                  'league',
                  pathParameters: {'leagueId': '$leagueId'},
                ),
                child: Text(loc.league_table),
              ),
          ],
        ),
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
