import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/challenges_providers.dart';
import 'challenge_tile.dart';

/// Open challenges for the home screen, the ones to answer first. Hidden
/// without any.
class ChallengesBlock extends ConsumerWidget {
  const ChallengesBlock({super.key});

  static const _count = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(challengesProvider(false));
    final hasError = state.hasError && !state.isLoading;
    final challenges = state.valueOrNull ?? const [];
    if (!hasError && challenges.isEmpty) return const SizedBox.shrink();
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final sorted = [
      ...challenges.where((challenge) => challenge.needsAnswerAt(now)),
      ...challenges.where((challenge) => !challenge.needsAnswerAt(now)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.challenges_title,
          actionLabel: loc.tasks_all,
          onAction: () => context.pushNamed('challenges'),
        ),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(challengesProvider))
        else
          for (final challenge in sorted.take(_count))
            ChallengeTile(challenge: challenge, now: now),
      ],
    );
  }
}
