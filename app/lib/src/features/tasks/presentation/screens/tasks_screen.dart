import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/profile/domain/level_reward.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_rewards_provider.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/task_board.dart';
import '../state/tasks_providers.dart';
import '../widgets/first_steps_block.dart';
import '../widgets/task_card.dart';

/// The level of the user, and the tasks of today and of this week.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(taskBoardProvider);
    final board = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(loc.tasks_title)),
      body: board != null && !state.hasError
          ? RefreshIndicator(
              onRefresh: () async {
                try {
                  ref.invalidate(taskBoardProvider);
                  await ref.read(taskBoardProvider.future);
                } catch (_) {
                  // The screen shows the failure from the provider's state.
                }
              },
              child: _Board(board),
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: loc.tasks_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(taskBoardProvider),
            ),
    );
  }
}

class _Board extends ConsumerWidget {
  const _Board(this.board);

  final TaskBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _Level(board),
        const SizedBox(height: 8),
        const FirstStepsBlock(),
        if (board.tasks.isEmpty) MessageView(text: loc.tasks_none),
        for (final (period, title) in [
          (TaskPeriod.day, loc.tasks_day),
          (TaskPeriod.week, loc.tasks_week),
        ])
          if (board.tasks.where((task) => task.period == period).toList()
              case final tasks when tasks.isNotEmpty) ...[
            const SizedBox(height: 8),
            SectionTitle(title),
            for (final task in tasks)
              TaskCard(key: ValueKey(task.id), task: task, now: now),
          ],
        const SizedBox(height: 16),
        Text(loc.tasks_xp_note, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _Level extends ConsumerWidget {
  const _Level(this.board);

  final TaskBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) => HeroBox(
    child: Builder(
      builder: (context) {
        final loc = AppLocalizations.of(context)!;
        final textTheme = Theme.of(context).textTheme;
        final palette = AppSkin.of(context).palette;
        final reward = ref.watch(levelRewardsEnabledProvider)
            ? LevelReward.after(board.level)
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    loc.tasks_level(board.level),
                    style: textTheme.headlineSmall?.copyWith(
                      color: palette.heroFigure,
                    ),
                  ),
                ),
                Text(
                  loc.tasks_xp(loc.number(board.xp)),
                  style: textTheme.titleMedium,
                ),
              ],
            ),
            LinearProgressIndicator(
              value: board.levelProgress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: palette.heroFigure,
              backgroundColor: palette.onHero.withValues(alpha: 0.2),
            ),
            Text(
              loc.tasks_next_level(loc.number(board.nextLevelXp - board.xp)),
            ),
            if (reward != null)
              Text(
                loc.level_rewards_next(
                  reward.level,
                  levelRewardTitle(loc, reward),
                ),
              ),
          ],
        );
      },
    ),
  );
}
