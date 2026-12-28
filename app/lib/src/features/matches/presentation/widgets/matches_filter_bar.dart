import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/match.dart';
import '../../domain/matches_filter.dart';
import '../state/leagues_providers.dart';
import '../state/matches_providers.dart';
import 'league_picker.dart';

/// One row: the button of the leagues, and a chip for each day with a match.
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
    final notifier = ref.read(matchesFilterProvider.notifier);

    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 8),
            child: _LeagueButton(matches: matches, filter: filter),
          ),
          const VerticalDivider(width: 1, indent: 16, endIndent: 16),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 8, right: 12),
              itemCount: days.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final day = index == 0 ? null : days[index - 1];
                return Center(
                  child: ChoiceChip(
                    label: Text(
                      day == null ? loc.matches_filter_all_days : loc.day(day),
                    ),
                    showCheckmark: false,
                    selected: filter.day == day,
                    onSelected: (_) => notifier.set(
                      MatchesFilter(day: day, leagueId: filter.leagueId),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the list of leagues. While only one league is shown it has the name of
/// that, and a cross to show all of them again.
class _LeagueButton extends ConsumerWidget {
  const _LeagueButton({required this.matches, required this.filter});

  final List<Match> matches;
  final MatchesFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final leagueId = filter.leagueId;
    void open() => showLeaguePicker(context, matches: matches);

    if (leagueId == null) {
      return FilledButton(
        onPressed: open,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
          minimumSize: const Size(48, 40),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, size: 18),
            const SizedBox(width: 6),
            Text(loc.matches_own_leagues),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      );
    }
    final name =
        ref.watch(leagueSplitProvider)?.leagues[leagueId]?.name ??
        matches
            .where((match) => match.leagueId == leagueId)
            .firstOrNull
            ?.leagueName ??
        loc.leagues_title;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 176),
      child: InputChip(
        label: Text(name, overflow: TextOverflow.ellipsis),
        selected: true,
        showCheckmark: false,
        onPressed: open,
        deleteButtonTooltipMessage: loc.matches_filter_clear,
        onDeleted: () => ref
            .read(matchesFilterProvider.notifier)
            .set(MatchesFilter(day: filter.day)),
      ),
    );
  }
}
