import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../quick_games.dart';

class QuickGamesScreen extends ConsumerWidget {
  const QuickGamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final games = ref.watch(quickGamesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(loc.play_quick_games)),
      body: games.isEmpty
          ? Center(child: Text(loc.play_quick_games_empty))
          : LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: (games.length + columns - 1) ~/ columns,
                  itemBuilder: (context, row) {
                    final start = row * columns;
                    final end = min(start + columns, games.length);
                    return CardGrid(
                      columns: columns,
                      children: [
                        for (final game in games.getRange(start, end))
                          game.poster(context, compact: true),
                      ],
                    );
                  },
                );
              },
            ),
    );
  }
}
