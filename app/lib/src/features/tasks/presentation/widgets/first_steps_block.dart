import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';

import '../../domain/task_board.dart';
import '../state/tasks_providers.dart';

/// Leads a new player through the game. Hidden when there is nothing to do.
class FirstStepsBlock extends ConsumerWidget {
  const FirstStepsBlock({super.key});

  /// Where a step can be done. The daily question is on the front page itself.
  static const _routes = {
    'machine': '/machine',
    'team': '/team',
    'ticket': '/matches',
    'daily_question': '/home',
    'friend': '/friends',
    'challenge': '/challenges/new',
    'push': '/settings',
  };

  Future<void> _open(BuildContext context, WidgetRef ref, String route) async {
    if (route == '/matches' || route == '/home') return context.go(route);
    await context.push(route);
    // It may have been done there.
    if (context.mounted) ref.invalidate(taskBoardProvider);
  }

  Future<void> _hide(BuildContext context, WidgetRef ref) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(tasksRepositoryProvider)?.hideFirstSteps();
      if (context.mounted) ref.invalidate(taskBoardProvider);
    } catch (error) {
      debugPrint('Hiding the first steps failed: $error');
      messenger.showSnackBar(
        SnackBar(content: Text(loc.unknown_error_try_again)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final steps =
        ref.watch(taskBoardProvider).valueOrNull?.firstSteps ??
        const <FirstStep>[];
    if (steps.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final now = ref.watchNow();
    final done = steps.where((step) => step.isCompleted).length;
    return GuideTarget(
      spot: GuideSpot.firstSteps,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loc.first_steps_title,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(loc.tasks_progress(done, steps.length)),
                  IconButton(
                    onPressed: () => _hide(context, ref),
                    tooltip: loc.first_steps_hide,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              for (final step in steps)
                ListTile(
                  contentPadding: const EdgeInsets.only(right: 8),
                  dense: true,
                  enabled: !step.isCompleted,
                  leading: Icon(
                    step.isCompleted
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: step.isCompleted ? theme.colorScheme.primary : null,
                  ),
                  title: Text(
                    step.title(loc.localeName),
                    style: theme.textTheme.bodyMedium,
                  ),
                  // The only step that has a closing.
                  subtitle: step.isClosedAt(now)
                      ? Text(loc.question_over_today)
                      : null,
                  trailing: Text(loc.tasks_xp('+${loc.number(step.xp)}')),
                  onTap: switch (_routes[step.code]) {
                    final route? => () => _open(context, ref, route),
                    null => null,
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
