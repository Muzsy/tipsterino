import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/level_reward.dart';
import '../state/level_rewards_provider.dart';

/// The frame that belongs to the level, around a round avatar. The avatar alone
/// while the level is unknown or has none.
class LevelFrame extends ConsumerWidget {
  const LevelFrame({super.key, required this.level, required this.child});

  final int? level;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = this.level;
    final reward = level == null || !ref.watch(levelRewardsEnabledProvider)
        ? null
        : LevelReward.at(level);
    return reward == null ? child : RewardFrame(reward: reward, child: child);
  }
}

/// The frame of one reward: a thin ring, then a thick one, then a star more on
/// it for each further reward.
class RewardFrame extends StatelessWidget {
  const RewardFrame({super.key, required this.reward, required this.child});

  final LevelReward reward;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomPaint(
      foregroundPainter: _FramePainter(
        width: reward == LevelReward.substitute ? 2 : 4,
        stars: math.max(0, reward.index - 1),
        color: colors.primary,
        background: colors.surface,
      ),
      child: Padding(padding: const EdgeInsets.all(8), child: child),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter({
    required this.width,
    required this.stars,
    required this.color,
    required this.background,
  });

  final double width;
  final int stars;
  final Color color;
  final Color background;

  static const _starRadius = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 5;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
    // Side by side, centered at the top.
    final step = 2.2 * _starRadius / radius;
    for (var i = 0; i < stars; i++) {
      final angle = -math.pi / 2 + (i - (stars - 1) / 2) * step;
      final star = _star(center + Offset.fromDirection(angle, radius));
      canvas
        ..drawPath(
          star,
          Paint()
            ..color = background
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        )
        ..drawPath(star, Paint()..color = color);
    }
  }

  Path _star(Offset center) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        center +
            Offset.fromDirection(
              -math.pi / 2 + i * math.pi / 5,
              i.isEven ? _starRadius : _starRadius * 0.45,
            ),
    ], true);

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.width != width ||
      old.stars != stars ||
      old.color != color ||
      old.background != background;
}
