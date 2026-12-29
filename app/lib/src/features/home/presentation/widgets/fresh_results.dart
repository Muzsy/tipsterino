import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/ticket_card.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/period_results_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/period_results_block.dart';
import 'package:tipsterino/src/features/play/presentation/state/play_games_provider.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/play_game_tile.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/home_providers.dart';

/// The new results of the games, of the last ticket, and of the week and the
/// month in one place. Hidden while there are none.
class FreshResults extends ConsumerWidget {
  const FreshResults({super.key});

  static const _games = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final games = ref.watch(playGamesProvider).freshAt(now);
    final lastSettled = ref.watch(homeLastSettledProvider);
    final hasError = lastSettled.hasError && !lastSettled.isLoading;
    final ticket = lastSettled.valueOrNull;
    final hasTicket = ticket != null && isRecentResult(ticket, now);
    final hasPeriods =
        ref.watch(periodResultsProvider).valueOrNull?.isNotEmpty ?? false;
    if (games.isEmpty && !hasError && !hasTicket && !hasPeriods) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.play_results,
          actionLabel: games.length > _games ? loc.tasks_all : null,
          onAction: () => context.go('/play'),
        ),
        for (final game in games.take(_games))
          PlayGameTile(game: game, now: now),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(homeLastSettledProvider))
        else if (hasTicket)
          TicketCard(ticket: ticket, now: now),
        const PeriodResultsBlock(),
      ],
    );
  }
}
