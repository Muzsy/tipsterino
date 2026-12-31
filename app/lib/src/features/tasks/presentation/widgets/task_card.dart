import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/shared/widgets/challenge_card.dart';

import '../../domain/task_board.dart';
import '../state/tasks_providers.dart';

/// Where a task of each metric can be done. One that only a newer server knows
/// cannot be tapped.
const _routes = {
  'ticket_leagues': '/matches',
  'matches': '/matches',
  'leagues': '/matches',
  'active_days': '/matches',
  'hits': '/matches',
  'question_answers': '/home',
  'question_hits': '/home',
  'challenges': '/challenges/new',
  'games': '/machine',
  'game_hits': '/machine',
};

/// A task. Tapping it opens the place where it can be done.
class TaskCard extends ConsumerWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.now,
    this.isFeatured = false,
  });

  final GameTask task;
  final DateTime now;
  final bool isFeatured;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isClosed = task.isClosedAt(now);
    final route =
        task.isCompleted || isClosed || !ref.watch(playHubEnabledProvider)
        ? null
        : _routes[task.metric];
    final loc = AppLocalizations.of(context)!;
    return ChallengeCard(
      kind: switch (task.period) {
        TaskPeriod.day => loc.tasks_kind_day,
        TaskPeriod.week when task.isShared => loc.tasks_kind_shared,
        TaskPeriod.week => loc.tasks_kind_week,
      },
      title: task.title(loc.localeName),
      done: task.progress,
      total: task.target,
      progressText: task.isCompleted
          ? loc.tasks_completed
          : loc.tasks_progress(task.progress, task.target),
      rewardText: loc.tasks_xp('+${loc.number(task.xp)}'),
      deadlineText: task.isCompleted
          ? null
          : isClosed
          ? loc.tasks_closed_today
          : loc.timeLeft((task.closesAt ?? task.endsAt).difference(now)),
      isFeatured: isFeatured,
      isCompleted: task.isCompleted,
      onTap: route == null ? null : () => _open(context, ref, route),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref, String route) async {
    // Pages of the menu.
    if (route == '/matches' || route == '/home') return context.go(route);
    await context.push(route);
    // It may have been done there.
    if (context.mounted) ref.invalidate(taskBoardProvider);
  }
}

extension TasksLabels on AppLocalizations {
  /// When no task can be done now.
  String noTaskLeft(TaskBoard board, DateTime now) =>
      board.hasClosedAt(now) ? tasks_none_left_today : tasks_all_done;
}

extension TimeLeftLabel on AppLocalizations {
  String timeLeft(Duration left) {
    if (left.inHours >= 48) return tasks_days_left(left.inDays);
    if (left.inMinutes >= 60) return tasks_hours_left(left.inHours);
    // The last minute does not read as zero.
    return tasks_minutes_left(left.inMinutes < 1 ? 1 : left.inMinutes);
  }
}
