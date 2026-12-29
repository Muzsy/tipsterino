import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/friends_button.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/leaderboard.dart';
import '../state/leaderboard_providers.dart';
import '../widgets/leaderboard_row.dart';
import '../widgets/podium.dart';

/// Who did best with settled tickets, among everyone or the user's friends.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  var _period = LeaderboardPeriod.week;
  var _scope = LeaderboardScope.everyone;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isSignedIn =
        ref.watch(authNotifierProvider).status == AuthStatus.authenticated;
    if (!isSignedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.leaderboardTab)),
        body: MessageView(
          text: loc.leaderboard_guest_notice,
          actionLabel: loc.logInButton,
          onAction: () => context.goNamed(
            'login',
            queryParameters: {'from': '/leaderboard'},
          ),
        ),
      );
    }
    final LeaderboardQuery query = (period: _period, scope: _scope);
    final state = ref.watch(leaderboardProvider(query));
    final leaderboard = state.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.leaderboardTab),
        actions: const [FriendsButton(), NotificationsBell()],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                SegmentedButton<LeaderboardPeriod>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (period, label) in [
                      (LeaderboardPeriod.week, loc.leaderboard_week),
                      (LeaderboardPeriod.month, loc.leaderboard_month),
                      (LeaderboardPeriod.all, loc.leaderboard_all),
                    ])
                      ButtonSegment(value: period, label: Text(label)),
                  ],
                  selected: {_period},
                  onSelectionChanged: (selection) =>
                      setState(() => _period = selection.single),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (scope, label) in [
                      (LeaderboardScope.everyone, loc.leaderboard_everyone),
                      (LeaderboardScope.friends, loc.leaderboard_friends),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _scope == scope,
                        onSelected: (_) => setState(() => _scope = scope),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: leaderboard != null && !state.hasError
                ? _Places(leaderboard: leaderboard, query: query)
                : state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : MessageView.error(
                    text: loc.leaderboard_load_error,
                    onRetry: () => ref.invalidate(leaderboardProvider(query)),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Places extends ConsumerWidget {
  const _Places({required this.leaderboard, required this.query});

  final Leaderboard leaderboard;
  final LeaderboardQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final Leaderboard(:entries, :endsAt) = leaderboard;
    final hasFriendsHint =
        query.scope == LeaderboardScope.friends &&
        entries.every(leaderboard.isMe);
    final own = leaderboard.isMeOutside(entries)
        ? OwnLeaderboardRow(leaderboard: leaderboard)
        : null;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              try {
                ref.invalidate(leaderboardProvider(query));
                await ref.read(leaderboardProvider(query).future);
              } catch (_) {
                // The screen shows the failure from the provider's state.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (entries.isEmpty)
                  MessageView(
                    scene: MessageScene.games,
                    text: loc.leaderboard_empty,
                    actionLabel: loc.bet_slip_to_matches,
                    onAction: () => context.go('/matches'),
                  )
                else ...[
                  Podium(leaderboard: leaderboard),
                  if (entries.length > Podium.places)
                    Card(
                      margin: const EdgeInsets.only(top: 8),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final entry in entries.skip(Podium.places))
                            LeaderboardRow(
                              key: ValueKey(entry.profile.id),
                              leaderboard: leaderboard,
                              entry: entry,
                              fillsWidth: true,
                            ),
                        ],
                      ),
                    ),
                ],
                if (hasFriendsHint)
                  MessageView(
                    scene: MessageScene.friends,
                    text: loc.leaderboard_no_friends,
                    actionLabel: loc.friends_title,
                    onAction: () => context.pushNamed('friends'),
                  ),
                const SizedBox(height: 12),
                Text(
                  [
                    loc.leaderboard_rules(leaderboard.minTickets),
                    if (endsAt != null)
                      loc.leaderboard_ends(loc.dateTime(endsAt)),
                  ].join(' '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        // Stays on screen below a long list.
        if (own != null)
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: own),
      ],
    );
  }
}
