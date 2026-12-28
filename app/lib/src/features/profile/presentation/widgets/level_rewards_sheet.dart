import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/match_feed/presentation/widgets/reaction_icon.dart';

import '../../domain/level_look.dart';
import '../level_reward_labels.dart';
import 'level_frame.dart';

/// Everything the levels give, and which of it is reached at [level].
Future<void> showLevelRewards(
  BuildContext context, {
  required LevelRewards rewards,
  required int level,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _LevelRewardsSheet(rewards: rewards.rewards, level: level),
);

class _LevelRewardsSheet extends StatelessWidget {
  const _LevelRewardsSheet({required this.rewards, required this.level});

  final List<LevelReward> rewards;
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
        for (final reward in rewards)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SizedBox.square(
              dimension: 40,
              child: Center(child: _RewardPicture(reward)),
            ),
            title: Text(loc.levelReward(reward)),
            subtitle: Text(loc.tasks_level(reward.level)),
            trailing: reward.level <= level
                ? Icon(
                    Icons.check_circle_outline,
                    semanticLabel: loc.level_rewards_reached,
                  )
                : null,
          ),
        Text(loc.level_rewards_endless),
      ],
    );
  }
}

class _RewardPicture extends StatelessWidget {
  const _RewardPicture(this.reward);

  final LevelReward reward;

  @override
  Widget build(BuildContext context) => switch (reward) {
    FrameReward(:final frame) => SizedBox.expand(
      child: LevelRing(frame: frame),
    ),
    ColorReward(:final color) => SizedBox.expand(
      child: LevelRing(frame: LevelFrameKind.starter, color: color),
    ),
    ReactionReward(:final reaction) => ExcludeSemantics(
      child: ReactionIcon(reaction, size: 32),
    ),
    PinReward() => const Icon(Icons.push_pin_outlined, size: 28),
  };
}
