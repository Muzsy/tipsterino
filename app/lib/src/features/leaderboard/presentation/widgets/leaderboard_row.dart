import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/shared/widgets/ranking_row.dart';

import '../../domain/leaderboard.dart';

/// A place of [leaderboard]. Opens the profile, unless a guest is looking.
class LeaderboardRow extends ConsumerWidget {
  const LeaderboardRow({
    super.key,
    required this.leaderboard,
    required this.entry,
  });

  final Leaderboard leaderboard;
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final isMe = leaderboard.isMe(entry);
    final hitRate = entry.hitRate;
    final tickets = loc.leaderboard_tickets(entry.tickets);
    final title = loc.lookTitle(
      ref.watch(lookProvider(entry.profile.id)).valueOrNull,
    );
    return RankingRow(
      place: entry.rank,
      avatar: ProfileAvatar(profile: entry.profile),
      name: isMe
          ? loc.leaderboard_me(entry.profile.nickname)
          : entry.profile.nickname,
      title: title,
      detail: hitRate == null
          ? tickets
          : '$tickets · ${loc.leaderboard_hit_rate(NumberFormat.percentPattern(loc.localeName).format(hitRate))}',
      score: '${entry.net > 0 ? '+' : ''}${loc.number(entry.net)}',
      isMe: isMe,
      onTap: leaderboard.me == null
          ? null
          : () => isMe
                ? context.go('/profile')
                : context.pushNamed(
                    'userProfile',
                    pathParameters: {'userId': entry.profile.id},
                  ),
    );
  }
}

/// The own row, with what is missing for a place.
class OwnLeaderboardRow extends StatelessWidget {
  const OwnLeaderboardRow({super.key, required this.leaderboard});

  final Leaderboard leaderboard;

  @override
  Widget build(BuildContext context) {
    final me = leaderboard.me!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        LeaderboardRow(leaderboard: leaderboard, entry: me),
        if (me.rank == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              AppLocalizations.of(
                context,
              )!.leaderboard_missing(leaderboard.minTickets - me.tickets),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
