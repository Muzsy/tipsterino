import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/cups_screen.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../quick_games.dart';
import '../state/play_games_provider.dart';
import 'new_game_posters.dart';
import 'play_game_tile.dart';
import 'team_and_results.dart';

/// Everything about the games in one place: what waits for the user, what is
/// running, new games, tasks, the team and the results.
class PlayHub extends ConsumerStatefulWidget {
  const PlayHub({super.key});

  @override
  ConsumerState<PlayHub> createState() => _PlayHubState();
}

class _PlayHubState extends ConsumerState<PlayHub> {
  // The page keeps this order even when its ListView recycles the posters.
  final _quickGameOrder = QuickGame.values.toList()..shuffle();
  bool? _wasCurrent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = MenuPage.maybeOf(context)?.isCurrent ?? true;
    if (isCurrent && _wasCurrent == false) {
      final enabled = ref.read(quickGamesProvider);
      final previous = _quickGameOrder.where(enabled.contains).firstOrNull;
      _quickGameOrder.shuffle();

      // A returning player gets a different featured game when possible.
      if (enabled.length > 1) {
        final first = _quickGameOrder.indexWhere(enabled.contains);
        if (_quickGameOrder[first] == previous) {
          final next = _quickGameOrder.indexWhere(
            (game) => game != previous && enabled.contains(game),
          );
          _quickGameOrder[first] = _quickGameOrder[next];
          _quickGameOrder[next] = previous!;
        }
      }
    }
    _wasCurrent = isCurrent;
  }

  void _reload() {
    reloadGames(ref);
    ref
      ..invalidate(teamProvider)
      ..invalidate(taskBoardProvider)
      ..invalidate(leaderboardProvider)
      ..invalidate(membershipProvider);
  }

  @override
  Widget build(BuildContext context) => RefreshOnReturn(
    onReturn: _reload,
    child: RefreshIndicator(
      onRefresh: () async {
        _reload();
        // What failed shows its own error.
        await ref
            .read(challengesProvider(false).future)
            .then((_) {}, onError: (_) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const _Waiting(),
          NewGamePosters(quickGameOrder: _quickGameOrder),
          const _Going(),
          const _Tasks(),
          const TeamAndResults(),
        ],
      ),
    ),
  );
}

/// What waits for the user. Nothing while there is none: the page starts with
/// the new games then.
class _Waiting extends ConsumerWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final games = ref.watch(playGamesProvider);
    final now = ref.watchNow();
    final invitations =
        ref.watch(teamInvitationsProvider).valueOrNull ?? const [];
    final cupInvitations = ref.watch(cupInvitationsProvider);
    final waiting = games.waitingAt(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (games.failed.isNotEmpty)
          LoadErrorCard(
            onRetry: () {
              for (final kind in games.failed) {
                reloadGames(ref, kind);
              }
            },
          ),
        if (waiting.isNotEmpty ||
            invitations.isNotEmpty ||
            cupInvitations.isNotEmpty) ...[
          SectionTitle(loc.play_waiting),
          for (final cup in cupInvitations) CupTile(cup: cup, now: now),
          for (final invitation in invitations)
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: ProfileAvatar(profile: invitation.inviter),
                title: Text(
                  loc.teams_invitation(
                    invitation.inviter.nickname,
                    invitation.teamName,
                  ),
                ),
                trailing: FilledButton(
                  onPressed: () => context.pushNamed('team'),
                  child: Text(loc.play_look),
                ),
                onTap: () => context.pushNamed('team'),
              ),
            ),
          PlayGameGrid(games: waiting, now: now),
        ],
      ],
    );
  }
}

/// What is running, and the new results.
class _Going extends ConsumerWidget {
  const _Going();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final games = ref.watch(playGamesProvider);
    final now = ref.watchNow();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, shown) in [
          (loc.play_running, games.runningAt(now)),
          (loc.play_results, games.freshAt(now)),
        ])
          if (shown.isNotEmpty) ...[
            SectionTitle(title),
            PlayGameGrid(games: shown, now: now),
          ],
      ],
    );
  }
}

/// The next task of the user alone, and the next one with others.
class _Tasks extends ConsumerWidget {
  const _Tasks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(taskBoardProvider);
    final board = state.valueOrNull;
    final hasError = state.hasError && !state.isLoading;
    if (!hasError && board == null) return const SizedBox.shrink();
    final now = ref.watchNow();
    final next = board?.nextOfEachKindAt(now) ?? const [];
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
        else if (board!.tasks.isEmpty)
          Text(loc.tasks_none)
        else if (next.isEmpty)
          Text(loc.noTaskLeft(board, now))
        else
          for (final task in next)
            TaskCard(key: ValueKey(task.id), task: task, now: now),
      ],
    );
  }
}
