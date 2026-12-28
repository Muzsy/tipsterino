import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/level_reward.dart';
import '../level_reward_labels.dart';
import 'level_frame.dart';

/// Every title with its frame, and which ones are reached at [level].
Future<void> showLevelRewards(BuildContext context, {required int level}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _LevelRewardsSheet(level: level),
    );

class _LevelRewardsSheet extends StatelessWidget {
  const _LevelRewardsSheet({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Text(
          loc.level_rewards_title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(loc.level_rewards_info),
        const SizedBox(height: 8),
        for (final reward in LevelReward.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: RewardFrame(
              reward: reward,
              child: const SizedBox.square(dimension: 32),
            ),
            title: Text(levelRewardTitle(loc, reward)),
            subtitle: Text(loc.tasks_level(reward.level)),
            trailing: reward.level <= level
                ? Icon(
                    Icons.check_circle_outline,
                    semanticLabel: loc.level_rewards_reached,
                  )
                : null,
          ),
      ],
    );
  }
}
