import 'package:flutter/material.dart';

import '../theme/app_skin.dart';
import 'hero_box.dart';
import 'pitch_progress.dart';

/// A task or a challenge: what to do, how far it is, what it is worth. The
/// reward is XP, never TippCoin.
class ChallengeCard extends StatelessWidget {
  const ChallengeCard({
    super.key,
    required this.kind,
    required this.title,
    required this.done,
    required this.total,
    required this.progressText,
    required this.rewardText,
    this.deadlineText,
    this.isFeatured = false,
    this.isCompleted = false,
    this.onTap,
  });

  /// For example "Weekly challenge".
  final String kind;
  final String title;
  final int done;
  final int total;
  final String progressText;
  final String rewardText;
  final String? deadlineText;

  /// At most one card of a screen stands out.
  final bool isFeatured;

  final bool isCompleted;

  /// Where it can be done.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final deadlineText = this.deadlineText;
    final foreground = isFeatured ? palette.onHero : palette.ink;
    final content = Builder(
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(child: Text(kind, style: textTheme.bodySmall)),
                if (deadlineText != null)
                  Text(deadlineText, style: textTheme.bodySmall),
              ],
            ),
            Text(title, style: textTheme.titleLarge),
            PitchProgress(value: total == 0 ? 0 : done / total),
            Row(
              spacing: 8,
              children: [
                if (isCompleted)
                  Icon(
                    Icons.check_circle,
                    color: isFeatured ? foreground : palette.success,
                  ),
                Expanded(child: Text(progressText)),
                if (isFeatured)
                  Text(rewardText, style: textTheme.titleMedium)
                else
                  _Reward(rewardText),
                if (onTap != null) Icon(Icons.chevron_right, color: foreground),
              ],
            ),
          ],
        );
      },
    );
    final card = isFeatured
        ? HeroBox(child: content)
        : Card(
            child: Padding(padding: const EdgeInsets.all(16), child: content),
          );
    if (onTap == null) return card;
    return MergeSemantics(
      child: Stack(
        children: [
          card,
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: AppSkin.of(context).cardRadius,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Reward extends StatelessWidget {
  const _Reward(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: skin.palette.hero,
        borderRadius: skin.controlRadius,
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(color: skin.palette.heroFigure),
      ),
    );
  }
}
