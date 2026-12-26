import 'package:flutter/material.dart';

import '../../domain/match.dart';
import 'match_card.dart';

/// Cards in one column, or in two where there is room.
class MatchRow extends StatelessWidget {
  const MatchRow({
    super.key,
    required this.matches,
    required this.columns,
    required this.now,
  });

  /// At most [columns] matches.
  final List<Match> matches;
  final int columns;
  final DateTime now;

  static int columnsFor(double width) => width >= 680 ? 2 : 1;

  /// Cuts [matches] into rows.
  static List<List<Match>> split(List<Match> matches, int columns) => [
    for (var i = 0; i < matches.length; i += columns)
      matches.sublist(
        i,
        i + columns < matches.length ? i + columns : matches.length,
      ),
  ];

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      for (final match in matches)
        Expanded(
          child: MatchCard(key: ValueKey(match.id), match: match, now: now),
        ),
      for (var i = matches.length; i < columns; i++) const Spacer(),
    ],
  );
}
