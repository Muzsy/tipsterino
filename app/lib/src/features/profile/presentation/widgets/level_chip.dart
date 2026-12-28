import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/level_reward.dart';
import '../level_reward_labels.dart';
import '../state/level_rewards_provider.dart';
import 'level_rewards_sheet.dart';

/// The level of a user, below the name, with the title that belongs to it. A tap
/// shows the other titles.
class LevelChip extends ConsumerWidget {
  const LevelChip(this.level, {super.key});

  final int level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    const icon = Icon(Icons.star, size: 18);
    final label = loc.tasks_level(level);
    if (!ref.watch(levelRewardsEnabledProvider)) {
      return Chip(avatar: icon, label: Text(label));
    }
    final reward = LevelReward.at(level);
    return ActionChip(
      avatar: icon,
      label: Text(
        reward == null ? label : '$label · ${levelRewardTitle(loc, reward)}',
      ),
      onPressed: () => showLevelRewards(context, level: level),
    );
  }
}
