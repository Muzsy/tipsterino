import 'package:flutter/material.dart';

import '../theme/app_skin.dart';
import 'hero_box.dart';
import 'progress_segments.dart';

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

  /// Above this a bar for each step would be too thin.
  static const _maxSegments = 10;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final deadlineText = this.deadlineText;
    final foreground = isFeatured ? palette.onHero : palette.ink;
    final content = Builder(
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        final segments = total <= _maxSegments ? total : _maxSegments;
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
            ProgressSegments(
              done: total == 0 ? 0 : done * segments ~/ total,
              total: segments,
              color: isFeatured ? palette.heroFigure : palette.link,
              restColor: foreground.withValues(alpha: 0.2),
            ),
            Row(
              spacing: 8,
              children: [
                if (isCompleted)
                  Icon(
                    Icons.check_circle,
                    color: isFeatured ? foreground : palette.success,
                  ),
                Expanded(child: Text(progressText)),
                Text(rewardText, style: textTheme.titleMedium),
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
