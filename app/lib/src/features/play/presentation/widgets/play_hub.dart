import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/presentation/screens/cups_screen.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/weekly_leaderboard_block.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/play_game.dart';
import '../state/play_games_provider.dart';
import 'play_game_tile.dart';

/// Everything about the games in one place: what waits for the user, what is
/// running, new games, tasks, the team and the results.
class PlayHub extends ConsumerWidget {
  const PlayHub({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefreshIndicator(
    onRefresh: () async {
      reloadGames(ref);
      ref
        ..invalidate(teamProvider)
        ..invalidate(taskBoardProvider)
        ..invalidate(leaderboardProvider);
      // What failed shows its own error.
      await ref
          .read(challengesProvider(false).future)
          .then((_) {}, onError: (_) {});
    },
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: const [_Games(), _NewGame(), _Tasks(), _TeamAndResults()],
    ),
  );
}

class _Games extends ConsumerWidget {
  const _Games();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final games = ref.watch(playGamesProvider);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final invitations =
        ref.watch(teamInvitationsProvider).valueOrNull ?? const [];
    final cupInvitations = ref.watch(cupInvitationsProvider);
    final waiting = games.waitingAt(now);
    final running = games.runningAt(now);
    final fresh = games.freshAt(now);
    List<Widget> tiles(List<PlayGame> games) => [
      for (final game in games) PlayGameTile(game: game, now: now),
    ];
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
          ...tiles(waiting),
        ] else if (games.isLoaded)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(loc.play_nothing),
          ),
        if (running.isNotEmpty) ...[
          SectionTitle(loc.play_running),
          ...tiles(running),
        ],
        if (fresh.isNotEmpty) ...[
          SectionTitle(loc.play_results),
          ...tiles(fresh),
        ],
      ],
    );
  }
}

class _NewGame extends ConsumerWidget {
  const _NewGame();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final canChallenge = ref.watch(challengesLeftProvider).valueOrNull != 0;
    final canStart = ref.watch(canStartMachineGameProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.play_new),
        GuideTarget(
          spot: GuideSpot.newGame,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Expanded(
                  child: _NewGameCard(
                    icon: Icons.sports_score,
                    title: loc.play_new_friend,
                    hint: canChallenge
                        ? loc.play_new_friend_hint
                        : loc.play_new_friend_used,
                    route: canChallenge ? 'newChallenge' : null,
                  ),
                ),
                if (ref.watch(machineGamesEnabledProvider))
                  Expanded(
                    child: _NewGameCard(
                      icon: Icons.smart_toy_outlined,
                      title: loc.play_new_machine,
                      hint: canStart
                          ? loc.play_new_machine_hint
                          : loc.machine_games_used,
                      route: canStart ? 'newMachineGame' : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (ref.watch(cupsEnabledProvider))
          _NewGameCard(
            icon: Icons.emoji_events_outlined,
            title: loc.cups_new,
            hint: loc.cups_new_hint,
            route: 'newCup',
          ),
      ],
    );
  }
}

class _NewGameCard extends StatelessWidget {
  const _NewGameCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String hint;

  /// Null while it cannot be started.
  final String? route;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final route = this.route;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: route == null ? null : () => context.pushNamed(route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Icon(icon),
              Text(title, style: textTheme.titleMedium),
              Text(hint, style: textTheme.bodySmall),
            ],
          ),
        ),
      ),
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
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final next = board?.nextOfEachKind ?? const [];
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
          Text(loc.tasks_all_done)
        else
          for (final task in next)
            TaskCard(key: ValueKey(task.id), task: task, now: now),
      ],
    );
  }
}

class _TeamAndResults extends ConsumerWidget {
  const _TeamAndResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final news = ref.watch(newsProvider);
    final team = ref.watch(teamProvider).valueOrNull;
    final place = ref
        .watch(leaderboardProvider(WeeklyLeaderboardBlock.query))
        .valueOrNull
        ?.me
        ?.rank;
    final hasTeams = ref.watch(teamsEnabledProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          hasTeams ? loc.play_team_and_results : loc.play_results_title,
        ),
        if (hasTeams)
          _Row(
            icon: Icons.groups,
            // The messages have their own number.
            news: team == null ? news.team : news.team - news.teamMessages,
            title: loc.teams_title,
            subtitle: team?.name ?? loc.play_team_hint,
            route: 'team',
            trailing: team == null
                ? null
                : TextButton.icon(
                    onPressed: () => context.pushNamed('teamChat'),
                    icon: NewsBadge(
                      count: news.teamMessages,
                      child: const Icon(Icons.chat_bubble_outline),
                    ),
                    label: Text(loc.play_chat),
                  ),
          ),
        if (ref.watch(cupsEnabledProvider))
          _Row(
            icon: Icons.emoji_events_outlined,
            title: loc.cups_title,
            subtitle: loc.cups_new_hint,
            route: 'cups',
          ),
        _Row(
          icon: Icons.emoji_events,
          title: loc.leaderboardTab,
          subtitle: place == null
              ? loc.play_leaderboard_hint
              : loc.play_place(loc.number(place)),
          route: 'leaderboard',
        ),
        _Row(
          icon: Icons.history,
          title: loc.play_closed,
          subtitle: loc.play_closed_hint,
          route: 'closedGames',
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    this.news = 0,
    required this.title,
    required this.subtitle,
    required this.route,
    this.trailing,
  });

  final IconData icon;
  final int news;
  final String title;
  final String subtitle;
  final String route;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: NewsBadge(count: news, child: Icon(icon)),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing ?? const Icon(Icons.chevron_right),
      onTap: () => context.pushNamed(route),
    ),
  );
}
