import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/leaderboard.dart';
import '../state/leaderboard_providers.dart';
import 'leaderboard_row.dart';

/// The first places of this week and the user's own, for the home screen.
/// Hidden until somebody has a place.
class WeeklyLeaderboardBlock extends ConsumerWidget {
  const WeeklyLeaderboardBlock({super.key});

  static const LeaderboardQuery query = (
    period: LeaderboardPeriod.week,
    scope: LeaderboardScope.everyone,
  );
  static const _places = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(leaderboardProvider(query));
    final leaderboard = state.valueOrNull;
    final hasError = state.hasError && !state.isLoading;
    final shown =
        leaderboard?.entries.take(_places).toList() ??
        const <LeaderboardEntry>[];
    if (!hasError && shown.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.home_leaderboard,
          actionLabel: loc.home_leaderboard_all,
          onAction: () => context.go('/leaderboard'),
        ),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(leaderboardProvider))
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  for (final entry in shown)
                    LeaderboardRow(leaderboard: leaderboard!, entry: entry),
                  if (leaderboard!.isMeOutside(shown))
                    OwnLeaderboardRow(leaderboard: leaderboard),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
