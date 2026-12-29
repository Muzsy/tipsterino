import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/shared/widgets/pitch_progress.dart';

import '../state/tasks_providers.dart';

/// The XP of the signed-in user and how much the next level needs. Nothing
/// until it is known.
class LevelProgress extends ConsumerWidget {
  const LevelProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(taskBoardProvider).valueOrNull;
    if (board == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PitchProgress(value: board.levelProgress),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              loc.tasks_xp(loc.number(board.xp)),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(
              loc.tasks_next_level(loc.number(board.nextLevelXp - board.xp)),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}
