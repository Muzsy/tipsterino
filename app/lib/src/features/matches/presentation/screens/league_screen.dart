import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/content_width.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';
import 'package:tipsterino/src/shared/widgets/ranking_row.dart';

import '../../domain/league_table.dart';
import '../state/league_table_providers.dart';
import '../widgets/standings_table.dart';

enum _View { table, scorers }

/// Table and top scorers of a league.
class LeagueScreen extends ConsumerStatefulWidget {
  const LeagueScreen({super.key, required this.leagueId});

  final int leagueId;

  @override
  ConsumerState<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends ConsumerState<LeagueScreen> {
  var _view = _View.table;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final provider = leagueTableProvider(widget.leagueId);
    final state = ref.watch(provider);
    final table = state.valueOrNull;

    return ContentWidth(
      child: Scaffold(
        appBar: AppBar(title: Text(table?.leagueName ?? loc.league_table)),
        body: state.isLoading && !state.hasValue
            ? const Center(child: CircularProgressIndicator())
            : state.hasError
            ? MessageView(
                text: loc.league_load_error,
                actionLabel: loc.common_retry,
                onAction: () => ref.invalidate(provider),
              )
            : table == null
            ? MessageView(text: loc.league_empty)
            : RefreshIndicator(
                onRefresh: () async {
                  try {
                    ref.invalidate(provider);
                    await ref.read(provider.future);
                  } catch (_) {
                    // The screen shows the failure from the provider's state.
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    SegmentedButton<_View>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: _View.table,
                          label: Text(loc.league_table),
                        ),
                        ButtonSegment(
                          value: _View.scorers,
                          label: Text(loc.league_scorers),
                        ),
                      ],
                      selected: {_view},
                      onSelectionChanged: (selection) =>
                          setState(() => _view = selection.single),
                    ),
                    const SizedBox(height: 12),
                    switch (_view) {
                      _View.table => _Standings(table),
                      _View.scorers => _Scorers(table.scorers),
                    },
                    const SizedBox(height: 12),
                    Text(
                      loc.league_updated(loc.dateTime(table.syncedAt)),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Standings extends StatelessWidget {
  const _Standings(this.table);

  final LeagueTable table;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (table.entries.isEmpty) return MessageView(text: loc.league_empty);
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    final zones = {for (final entry in table.entries) entry.zone};
    final groups = table.groups;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 560;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final MapEntry(key: name, value: entries) in groups.entries)
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // The name of the only group repeats the league.
                      if (groups.length > 1 && name != null)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(name, style: textTheme.titleMedium),
                        ),
                      StandingsTable(entries: entries, isWide: isWide),
                    ],
                  ),
                ),
              ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (final (zone, color, label) in [
                  (
                    TableZone.promotion,
                    palette.success,
                    loc.league_zone_promotion,
                  ),
                  (
                    TableZone.relegation,
                    palette.error,
                    loc.league_zone_relegation,
                  ),
                ])
                  if (zones.contains(zone))
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        ZoneBar(color),
                        Flexible(
                          child: Text(label, style: textTheme.bodySmall),
                        ),
                      ],
                    ),
              ],
            ),
            Text(
              isWide ? loc.league_legend_wide : loc.league_legend,
              style: textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _Scorers extends StatelessWidget {
  const _Scorers(this.scorers);

  final List<Scorer> scorers;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (scorers.isEmpty) return MessageView(text: loc.league_scorers_empty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final scorer in scorers)
          RankingRow(
            // Equal goals share a place.
            place: 1 + scorers.where((s) => s.goals > scorer.goals).length,
            avatar: TeamPicture(scorer.club, height: 28),
            name: scorer.player,
            detail: loc.league_scorer_detail(scorer.club, scorer.assists),
            score: loc.league_scorer_goals(scorer.goals),
          ),
      ],
    );
  }
}
