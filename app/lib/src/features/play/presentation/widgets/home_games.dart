import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/play_game.dart';
import '../state/play_games_provider.dart';
import 'play_game_tile.dart';

/// Every game that waits for the user, the nearest deadline first. The others
/// are on the Play tab.
class HomeWaitingGames extends ConsumerWidget {
  const HomeWaitingGames({super.key});

  /// The team match and the machine always have a place.
  static const _challenges = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final games = ref.watch(playGamesProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final waiting = games.waitingAt(now);
    if (waiting.isEmpty && games.failed.isEmpty) return const SizedBox.shrink();
    final hidden = waiting
        .where((game) => game.kind == GameKind.challenge)
        .skip(_challenges)
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.play_waiting,
          actionLabel: hidden.isEmpty ? null : loc.tasks_all,
          onAction: () => context.go('/play'),
        ),
        if (games.failed.isNotEmpty)
          LoadErrorCard(
            onRetry: () {
              for (final kind in games.failed) {
                reloadGames(ref, kind);
              }
            },
          ),
        for (final game in waiting)
          if (!hidden.contains(game)) PlayGameTile(game: game, now: now),
      ],
    );
  }
}

/// One game to start, while none waits for the user.
class HomeGameOffer extends ConsumerWidget {
  const HomeGameOffer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(playGamesProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    if (!games.isLoaded || games.waitingAt(now).isNotEmpty) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context)!;
    final hasMachine = ref.watch(canStartMachineGameProvider);
    if (!hasMachine && ref.watch(challengesLeftProvider).valueOrNull == 0) {
      return const SizedBox.shrink();
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: hasMachine
            ? const RobotPicture(height: 48)
            : const Icon(Icons.sports_score),
        title: Text(
          hasMachine ? loc.highlight_do_machine : loc.play_challenges_hint,
        ),
        subtitle: Text(
          hasMachine ? loc.play_machine_any_time : loc.play_new_friend_hint,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            context.pushNamed(hasMachine ? 'newMachineGame' : 'newChallenge'),
      ),
    );
  }
}
