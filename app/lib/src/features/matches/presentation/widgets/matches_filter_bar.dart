import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/match.dart';
import '../../domain/matches_filter.dart';
import '../state/matches_providers.dart';

/// Day and league chips for the days and leagues that have a match.
class MatchesFilterBar extends ConsumerWidget {
  const MatchesFilterBar({
    super.key,
    required this.matches,
    required this.filter,
  });

  final List<Match> matches;
  final MatchesFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final days = {for (final match in matches) match.localDay}.toList()..sort();
    final byLeague = {for (final match in matches) match.leagueId: match};
    final leagues = byLeague.values.toList()
      ..sort((a, b) => a.leagueSortOrder.compareTo(b.leagueSortOrder));
    final notifier = ref.read(matchesFilterProvider.notifier);
    final dayFormat = DateFormat.MMMEd(loc.localeName);

    return Column(
      children: [
        _ChipRow(
          children: [
            ChoiceChip(
              label: Text(loc.matches_filter_all_days),
              selected: filter.day == null,
              onSelected: (_) =>
                  notifier.set(MatchesFilter(leagueId: filter.leagueId)),
            ),
            for (final day in days)
              ChoiceChip(
                label: Text(dayFormat.format(day)),
                selected: filter.day == day,
                onSelected: (_) => notifier.set(
                  MatchesFilter(day: day, leagueId: filter.leagueId),
                ),
              ),
          ],
        ),
        _ChipRow(
          children: [
            ChoiceChip(
              label: Text(loc.matches_filter_all_leagues),
              selected: filter.leagueId == null,
              onSelected: (_) => notifier.set(MatchesFilter(day: filter.day)),
            ),
            for (final league in leagues)
              ChoiceChip(
                label: Text(league.leagueName),
                selected: filter.leagueId == league.leagueId,
                onSelected: (_) => notifier.set(
                  MatchesFilter(day: filter.day, leagueId: league.leagueId),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) => Center(child: children[index]),
      ),
    );
  }
}
