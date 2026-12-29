import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/teams/domain/team_match.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';

import '../../domain/play_game.dart';
import '../state/play_games_provider.dart';
import '../widgets/play_game_tile.dart';

/// The games that are over, of every kind, the latest first.
class ClosedGamesScreen extends ConsumerWidget {
  const ClosedGamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final games = ref.watch(playGamesProvider);
    final past = ref.watch(pastTeamMatchesProvider);
    final latest = ref.watch(teamMatchProvider).valueOrNull?.roundId;
    final hasError =
        games.failed.isNotEmpty || past.hasError && !past.isLoading;
    final rows = <(DateTime, Widget)>[
      for (final game in games.all)
        if (game.closedAt case final closedAt?
            // A round of the machine that the user missed was no game.
            when game is ChallengeGame || game.hasResult)
          (closedAt, PlayGameTile(game: game, now: now)),
      for (final match in past.valueOrNull ?? const <TeamMatchScore>[])
        if (match.closedAt case final closedAt? when match.roundId != latest)
          (closedAt, _PastTeamMatch(match)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    void reload() {
      reloadGames(ref);
      ref.invalidate(pastTeamMatchesProvider);
    }

    return Scaffold(
      appBar: AppBar(title: Text(loc.play_closed)),
      body: rows.isEmpty && !hasError
          ? games.isLoaded && past.hasValue
                ? MessageView(
                    scene: MessageScene.games,
                    text: loc.play_closed_empty,
                    hint: loc.play_closed_empty_hint,
                    actionLabel: loc.play_new,
                    onAction: () => context.go('/play'),
                  )
                : const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                reload();
                await ref
                    .read(pastTeamMatchesProvider.future)
                    .then((_) {}, onError: (_) {});
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (hasError) LoadErrorCard(onRetry: reload),
                  for (final (_, row) in rows) row,
                ],
              ),
            ),
    );
  }
}

/// Only its result is known, so it cannot be opened.
class _PastTeamMatch extends StatelessWidget {
  const _PastTeamMatch(this.match);

  final TeamMatchScore match;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.groups),
        title: Text(loc.teams_versus(loc.teamOpponent(match))),
        subtitle: Text(loc.teamResult(match)),
        trailing: Text(
          loc.teamScore(match),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
