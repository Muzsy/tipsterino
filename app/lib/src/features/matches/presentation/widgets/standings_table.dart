import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../../domain/league_table.dart';

/// One group of a league table. Won, drawn and lost matches need a wide screen.
class StandingsTable extends StatelessWidget {
  const StandingsTable({
    super.key,
    required this.entries,
    required this.isWide,
  });

  final List<TableEntry> entries;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    final columns = <(String, String Function(TableEntry))>[
      (loc.league_played, (entry) => '${entry.played}'),
      if (isWide) ...[
        (loc.league_won, (entry) => '${entry.won}'),
        (loc.league_drawn, (entry) => '${entry.drawn}'),
        (loc.league_lost, (entry) => '${entry.lost}'),
        (
          loc.league_goals,
          (entry) => '${entry.goalsFor}–${entry.goalsAgainst}',
        ),
      ],
      (loc.league_goal_difference, (entry) => _signed(entry.goalDifference)),
      (loc.league_points, (entry) => '${entry.points}'),
    ];

    Widget cell(Widget child, {bool isNumber = true}) => Padding(
      padding: EdgeInsets.symmetric(horizontal: isNumber ? 6 : 4, vertical: 8),
      child: child,
    );

    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: {
        0: const IntrinsicColumnWidth(),
        1: const FlexColumnWidth(),
        for (var i = 0; i < columns.length; i++)
          i + 2: const IntrinsicColumnWidth(),
      },
      children: [
        TableRow(
          children: [
            const SizedBox(),
            cell(
              Text(loc.league_club, style: textTheme.bodySmall),
              isNumber: false,
            ),
            for (final (title, _) in columns)
              cell(
                Text(
                  title,
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
          ],
        ),
        for (final entry in entries)
          TableRow(
            key: ValueKey(entry.club),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: palette.line)),
            ),
            children: [
              cell(
                _Rank(
                  entry.rank,
                  color: switch (entry.zone) {
                    TableZone.promotion => palette.success,
                    TableZone.relegation => palette.error,
                    null => Colors.transparent,
                  },
                ),
                isNumber: false,
              ),
              cell(
                Row(
                  spacing: 8,
                  children: [
                    TeamPicture(entry.club, height: 24),
                    Expanded(
                      child: Text(
                        entry.club,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                isNumber: false,
              ),
              for (final (index, (_, value)) in columns.indexed)
                cell(
                  Text(
                    value(entry),
                    textAlign: TextAlign.end,
                    style: index == columns.length - 1
                        ? textTheme.titleSmall
                        : textTheme.bodyMedium,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  static String _signed(int value) => value > 0 ? '+$value' : '$value';
}

/// The place, with a bar in the colour of its zone.
class _Rank extends StatelessWidget {
  const _Rank(this.rank, {required this.color});

  final int rank;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      ZoneBar(color),
      Text('$rank', style: Theme.of(context).textTheme.titleSmall),
    ],
  );
}

class ZoneBar extends StatelessWidget {
  const ZoneBar(this.color, {super.key});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 4,
    height: 20,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
