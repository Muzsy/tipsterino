import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/shared/widgets/ranking_row.dart';

import '../../domain/leaderboard.dart';
import '../leaderboard_labels.dart';

/// A place of [leaderboard]. Opens the profile, unless a guest is looking.
class LeaderboardRow extends ConsumerWidget {
  const LeaderboardRow({
    super.key,
    required this.leaderboard,
    required this.entry,
    this.fillsWidth = false,
  });

  final Leaderboard leaderboard;
  final LeaderboardEntry entry;

  /// Whether it is in a card without a margin.
  final bool fillsWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final isMe = leaderboard.isMe(entry);
    final hitRate = loc.leaderboardHitRate(entry);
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
      detail: hitRate == null ? tickets : '$tickets · $hitRate',
      score: loc.leaderboardScore(entry),
      isMe: isMe,
      fillsWidth: fillsWidth,
      onTap: leaderboard.me == null
          ? null
          : () => openLeaderboardProfile(context, leaderboard, entry),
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
