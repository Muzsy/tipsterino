import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/tasks_providers.dart';
import 'task_card.dart';

/// The next task to do, for the home screen. Hidden without tasks.
class TasksBlock extends ConsumerWidget {
  const TasksBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(taskBoardProvider);
    final board = state.valueOrNull;
    final hasError = state.hasError && !state.isLoading;
    if (!hasError && (board == null || board.tasks.isEmpty)) {
      return const SizedBox.shrink();
    }
    final next = board?.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.tasks_title,
          actionLabel: loc.tasks_all,
          onAction: () => context.pushNamed('tasks'),
        ),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(taskBoardProvider))
        else if (next == null)
          Text(loc.tasks_all_done)
        else
          TaskCard(
            task: next,
            now: ref.watch(clockProvider).valueOrNull ?? DateTime.now(),
            isFeatured: true,
          ),
      ],
    );
  }
}
