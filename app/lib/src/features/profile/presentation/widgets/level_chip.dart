import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';

import 'package:tipsterino/src/features/first_players/first_players.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';

import '../level_reward_labels.dart';
import '../state/level_looks_providers.dart';
import 'level_rewards_sheet.dart';

/// The level of a user with the title that they wear, and their badges: that of
/// the first players, that of a member and the pinned ones. A tap shows what the levels give.
class LevelChip extends ConsumerWidget {
  const LevelChip(this.level, {super.key, required this.userId});

  final int level;
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    const icon = Icon(Icons.star, size: 18);
    final label = loc.tasks_level(level);
    final rewards = ref.watch(levelRewardsProvider).valueOrNull;
    final clubMonths = ref.watch(clubMonthsProvider(userId)).valueOrNull;
    final isFirst =
        ref.watch(isFirstPlayerProvider(userId)).valueOrNull ?? false;
    if (rewards == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Chip(avatar: icon, label: Text(label)),
          if (isFirst) const FirstPlayerBadge(),
          if (clubMonths != null) ClubBadge(clubMonths),
        ],
      );
    }
    final look = ref.watch(lookProvider(userId)).valueOrNull;
    final title = loc.lookTitle(look);
    final badges = look?.badges ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ActionChip(
          avatar: icon,
          label: Text(title == null ? label : '$label · $title'),
          onPressed: () => showLevelRewards(
            context,
            rewards: rewards,
            level: level,
            isOwn: ref.read(currentUserIdProvider) == userId,
          ),
        ),
        if (isFirst || badges.isNotEmpty || clubMonths != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (isFirst) const FirstPlayerBadge(),
              if (clubMonths != null) ClubBadge(clubMonths),
              for (final badge in badges)
                Tooltip(
                  message: loc.badgeName(badge),
                  child: Container(
                    // Keeps it apart from a ground of the same colour.
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: SceneInk.white,
                      shape: BoxShape.circle,
                    ),
                    child: BadgePicture(badge, radius: 16),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
