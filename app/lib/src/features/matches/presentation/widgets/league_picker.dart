import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/text/plain_letters.dart';

import '../../domain/league.dart';
import '../../domain/match.dart';
import '../../domain/matches_filter.dart';
import '../league_labels.dart';
import '../state/leagues_providers.dart';
import '../state/own_leagues_provider.dart';
import '../state/matches_providers.dart';

/// Lets the user mark the own leagues, or narrow the match list to one league.
Future<void> showLeaguePicker(
  BuildContext context, {
  required List<Match> matches,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _LeaguePicker(matches),
);

class _LeaguePicker extends ConsumerStatefulWidget {
  const _LeaguePicker(this.matches);

  final List<Match> matches;

  @override
  ConsumerState<_LeaguePicker> createState() => _LeaguePickerState();
}

class _LeaguePickerState extends ConsumerState<_LeaguePicker> {
  String _query = '';

  /// As the leagues were when the list opened, so that none of them moves away
  /// from under the finger.
  List<League>? _own;
  List<League> _others = const [];
  List<League> _extra = const [];

  void _group(LeagueSplit split) {
    if (_own != null) return;
    final leagues = {
      for (final match in widget.matches)
        match.leagueId: League(
          id: match.leagueId,
          name: match.leagueName,
          sortOrder: match.leagueSortOrder,
        ),
      ...split.leagues,
    }.values.toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _own = [
      for (final league in leagues)
        if (split.isOwn(league.id)) league,
    ];
    _others = [
      for (final league in leagues)
        if (!split.isOwn(league.id) && !split.isReserve(league.id)) league,
    ];
    _extra = [
      for (final league in leagues)
        if (split.isReserve(league.id)) league,
    ];
  }

  void _toggle(LeagueSplit split, League league) {
    final own = {
      for (final league in [...?_own, ..._others])
        if (split.isOwn(league.id)) league.id,
    };
    if (!own.remove(league.id)) own.add(league.id);
    ref.read(ownLeaguesProvider.notifier).choose(own);
  }

  void _showOnly(League league) {
    // On any day: the league may have no match on the chosen one.
    ref
        .read(matchesFilterProvider.notifier)
        .set(MatchesFilter(leagueId: league.id));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final split = ref.watch(leagueSplitProvider);
    if (split == null) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    _group(split);

    final counts = <int, int>{};
    for (final match in widget.matches) {
      counts.update(match.leagueId, (count) => count + 1, ifAbsent: () => 1);
    }
    final query = plainLetters(_query);
    List<Widget> rows(List<League> leagues) => [
      for (final league in leagues)
        if (plainLetters(
          '${league.name} ${loc.country(league.countryCode) ?? ''}',
        ).contains(query))
          _LeagueRow(
            league: league,
            matchCount: counts[league.id] ?? 0,
            isOwn: split.isOwn(league.id),
            onToggle: split.isReserve(league.id)
                ? null
                : () => _toggle(split, league),
            onTap: () => _showOnly(league),
          ),
    ];
    final own = rows(_own!);
    final others = rows(_others);
    final extra = rows(_extra);

    return FractionallySizedBox(
      heightFactor: 0.92,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        loc.leagues_title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(loc.common_done),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (text) => setState(() => _query = text),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: loc.leagues_search,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  if (own.isNotEmpty) _GroupTitle(loc.matches_own_leagues),
                  ...own,
                  if (others.isNotEmpty) _GroupTitle(loc.matches_other_leagues),
                  ...others,
                  if (extra.isNotEmpty) _GroupTitle(loc.matches_extra),
                  ...extra,
                  if (own.isEmpty && others.isEmpty && extra.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(loc.leagues_search_empty),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _LeagueRow extends StatelessWidget {
  const _LeagueRow({
    required this.league,
    required this.matchCount,
    required this.isOwn,
    required this.onToggle,
    required this.onTap,
  });

  final League league;
  final int matchCount;
  final bool isOwn;

  /// Null for a league that cannot be an own one.
  final VoidCallback? onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final hasMatches = matchCount > 0;
    final note = [
      ?loc.country(league.countryCode),
      if (!hasMatches) loc.leagues_no_matches,
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 8, right: 16),
      horizontalTitleGap: 4,
      leading: onToggle == null
          ? const SizedBox(width: 40)
          : IconButton(
              isSelected: isOwn,
              icon: const Icon(Icons.star_border),
              selectedIcon: const Icon(Icons.star),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              tooltip: isOwn
                  ? loc.leagues_remove(league.name)
                  : loc.leagues_add(league.name),
              onPressed: onToggle,
            ),
      title: Text(league.name),
      subtitle: note.isEmpty ? null : Text(note),
      trailing: hasMatches
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(loc.matches_count(matchCount)),
                const Icon(Icons.chevron_right),
              ],
            )
          : null,
      onTap: hasMatches ? onTap : null,
    );
  }
}
