import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/play_game.dart';
import '../state/play_games_provider.dart';
import 'play_game_tile.dart';

/// The games of a kind for the home screen: only what waits for the user, and
/// the results of the last days. The others are on the Play tab.
class HomeGames extends ConsumerWidget {
  const HomeGames(this.kind, {super.key});

  final GameKind kind;

  static const _count = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final games = ref.watch(playGamesProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final shown = [
      ...games.waitingAt(now),
      ...games.freshAt(now),
    ].where((game) => game.kind == kind);
    final hasFailed = games.failed.contains(kind);
    if (shown.isEmpty && !hasFailed) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          switch (kind) {
            GameKind.challenge => loc.challenges_title,
            GameKind.machine => loc.machine_title,
            GameKind.team => loc.teams_title,
          },
          actionLabel: shown.length > _count ? loc.tasks_all : null,
          onAction: () => context.go('/play'),
        ),
        if (hasFailed) LoadErrorCard(onRetry: () => reloadGames(ref, kind)),
        for (final game in shown.take(_count))
          PlayGameTile(game: game, now: now),
      ],
    );
  }
}

/// One game to start, while there is no other game on the home screen.
class HomeGameOffer extends ConsumerWidget {
  const HomeGameOffer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(playGamesProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    if (!games.isLoaded ||
        games.waitingAt(now).isNotEmpty ||
        games.freshAt(now).isNotEmpty) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context)!;
    final hasMachine = ref.watch(machineGamesEnabledProvider);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(
          hasMachine ? Icons.smart_toy_outlined : Icons.sports_score,
        ),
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
