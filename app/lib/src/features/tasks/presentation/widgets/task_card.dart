import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/shared/widgets/challenge_card.dart';

import '../../domain/task_board.dart';

class TaskCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ChallengeCard(
      kind: switch (task.period) {
        TaskPeriod.day => loc.tasks_kind_day,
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
          : loc.timeLeft(task.endsAt.difference(now)),
      isFeatured: isFeatured,
      isCompleted: task.isCompleted,
    );
  }
}

extension TimeLeftLabel on AppLocalizations {
  String timeLeft(Duration left) {
    if (left.inHours >= 48) return tasks_days_left(left.inDays);
    if (left.inMinutes >= 60) return tasks_hours_left(left.inHours);
    // The last minute does not read as zero.
    return tasks_minutes_left(left.inMinutes < 1 ? 1 : left.inMinutes);
  }
}
