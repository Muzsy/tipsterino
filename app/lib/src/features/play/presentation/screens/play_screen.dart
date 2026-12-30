import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friends_button.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/machine/presentation/machine_labels.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';

import '../state/play_games_provider.dart';
import '../state/play_providers.dart';
import '../widgets/play_hub.dart';

/// The games with others and against the machine, and the leaderboard.
class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final isSignedIn =
        ref.watch(authNotifierProvider).status == AuthStatus.authenticated;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.playTab),
        actions: [const FriendsButton(), const NotificationsBell()],
      ),
      body: isSignedIn
          ? ref.watch(playHubEnabledProvider)
                ? const PlayHub()
                : const _Games()
          : MessageView(
              text: loc.play_guest_notice,
              actionLabel: loc.logInButton,
              onAction: () =>
                  context.goNamed('login', queryParameters: {'from': '/play'}),
            ),
    );
  }
}

/// The list from before the hub. What could not be loaded shows its hint, and its own page has the error.
class _Games extends ConsumerWidget {
  const _Games();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final news = ref.watch(newsProvider);
    final now = ref.watchNow();
    final challenges =
        ref.watch(challengesProvider(false)).valueOrNull?.length ?? 0;
    final hasMachine = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.valueOrNull?['machine_enabled'] == 1,
      ),
    );
    final round = ref.watch(machineRoundProvider).valueOrNull;
    final hasMachineGames = ref.watch(machineGamesEnabledProvider);
    final canStart = ref.watch(canStartMachineGameProvider);
    final hasTeams = ref.watch(teamsEnabledProvider);
    final match = ref.watch(teamMatchProvider).valueOrNull;
    return RefreshOnReturn(
      onReturn: () => reloadGames(ref),
      child: RefreshIndicator(
        onRefresh: () async {
          reloadGames(ref);
          await ref
              .refresh(challengesProvider(false).future)
              .then((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _Game(
              icon: Icons.sports_score,
              news: news.challengeIds.length,
              title: loc.challenges_title,
              subtitle: challenges > 0
                  ? loc.play_challenges_open(challenges)
                  : loc.play_challenges_hint,
              route: 'challenges',
            ),
            if (hasMachine)
              _Game(
                icon: Icons.smart_toy_outlined,
                title: loc.machine_title,
                subtitle:
                    round != null && round.isActiveAt(now) && !round.isFinished
                    ? loc.machineStatus(round, now)
                    : hasMachineGames
                    ? canStart
                          ? loc.play_machine_any_time
                          : loc.machine_games_used
                    : round != null && round.isActiveAt(now)
                    ? loc.machineStatus(round, now)
                    : loc.play_machine_hint,
                route: 'machine',
              ),
            if (hasTeams)
              _Game(
                icon: Icons.groups,
                news: news.team,
                title: loc.teams_title,
                subtitle: match == null
                    ? loc.play_team_hint
                    : loc.teamStatus(match, now),
                route: 'team',
              ),
            if (ref.watch(cupsEnabledProvider))
              _Game(
                icon: Icons.emoji_events_outlined,
                title: loc.cups_title,
                subtitle: loc.cups_new_hint,
                route: 'cups',
              ),
            _Game(
              icon: Icons.emoji_events,
              title: loc.leaderboardTab,
              subtitle: loc.play_leaderboard_hint,
              route: 'leaderboard',
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => context.pushNamed('newChallenge'),
              icon: const Icon(Icons.add),
              label: Text(loc.challenges_new),
            ),
          ],
        ),
      ),
    );
  }
}

class _Game extends StatelessWidget {
  const _Game({
    required this.icon,
    this.news = 0,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final int news;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: NewsBadge(count: news, child: Icon(icon)),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.pushNamed(route),
    ),
  );
}
