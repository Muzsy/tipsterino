import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';

import '../../domain/level_look.dart';

/// A round picture of [radius] in the frame that the user wears, with the first
/// pinned badge in the corner. The picture gets smaller, so the whole takes up as
/// much room as without a frame.
class FramedPicture extends StatelessWidget {
  const FramedPicture({
    super.key,
    required this.radius,
    required this.look,
    this.hasHat = false,
    required this.picture,
  });

  final double radius;
  final LevelLook? look;

  /// Whether the top is covered.
  final bool hasHat;

  /// Builds the picture with the radius that is left for it.
  final Widget Function(double radius) picture;

  /// Below this only the ring can be made out.
  static const _smallestWithDetails = 16.0;

  @override
  Widget build(BuildContext context) {
    final look = this.look;
    final frame = look?.frame;
    final badge = radius < _smallestWithDetails
        ? null
        : look?.badges.firstOrNull;
    if (frame == null && badge == null) return picture(radius);
    return SizedBox.square(
      dimension: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (frame == null)
            picture(radius)
          else ...[
            picture(radius * 0.8),
            Positioned.fill(
              child: LevelRing(
                frame: frame,
                color: look?.color,
                plate: look?.plate,
                isUpsideDown: hasHat,
              ),
            ),
          ],
          if (badge != null)
            Positioned(
              left: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.surface,
                ),
                child: BadgePicture(badge, radius: radius * 0.34),
              ),
            ),
        ],
      ),
    );
  }
}

/// The ring of a frame: a thin one, then a thick one, then a star more on it for
/// each further frame. Past the last one the level is on it. They are at the top.
class LevelRing extends StatelessWidget {
  const LevelRing({
    super.key,
    required this.frame,
    this.color,
    this.plate,
    this.isUpsideDown = false,
  });

  final LevelFrameKind frame;

  /// Null for the colour of the page.
  final FrameColor? color;
  final int? plate;

  /// The stars and the level are at the bottom then.
  final bool isUpsideDown;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _RingPainter(
          isThin: frame == LevelFrameKind.substitute,
          stars: math.max(0, frame.index - 1),
          plate: plate,
          isUpsideDown: isUpsideDown,
          colors: color?.colors ?? [colors.primary],
          background: colors.surface,
          plateStyle: TextStyle(
            fontFamily: Theme.of(context).textTheme.labelSmall?.fontFamily,
            fontWeight: FontWeight.bold,
            color: colors.surface,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.isThin,
    required this.stars,
    required this.plate,
    required this.isUpsideDown,
    required this.colors,
    required this.background,
    required this.plateStyle,
  });

  final bool isThin;
  final int stars;
  final int? plate;
  final bool isUpsideDown;
  final List<Color> colors;
  final Color background;
  final TextStyle plateStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final width = outer * (isThin ? 0.05 : 0.1);
    final radius = outer - width / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (colors case [final color]) {
      ring.color = color;
    } else {
      ring.shader = SweepGradient(
        colors: colors,
        // From the top, where the first and the last colour meet.
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(Rect.fromCircle(center: center, radius: outer));
    }
    canvas.drawCircle(center, radius, ring);
    if (outer < FramedPicture._smallestWithDetails) return;

    final mark = Paint()..color = colors.first;
    if (plate case final plate?) {
      _paintPlate(
        canvas,
        center.translate(0, isUpsideDown ? radius : -radius),
        outer,
        plate,
        mark,
      );
      return;
    }
    final starRadius = outer * 0.17;
    // Side by side, centered.
    final step = 2.2 * starRadius / radius;
    for (var i = 0; i < stars; i++) {
      final middle = isUpsideDown ? math.pi / 2 : -math.pi / 2;
      final angle = middle + (i - (stars - 1) / 2) * step;
      final star = _star(
        center + Offset.fromDirection(angle, radius),
        starRadius,
      );
      canvas
        ..drawPath(star, _outline(starRadius * 0.4))
        ..drawPath(star, mark);
    }
  }

  Paint _outline(double width) => Paint()
    ..color = background
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  void _paintPlate(
    Canvas canvas,
    Offset center,
    double outer,
    int plate,
    Paint mark,
  ) {
    final text = TextPainter(
      text: TextSpan(
        text: '$plate',
        style: plateStyle.copyWith(fontSize: outer * 0.36, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: text.width + outer * 0.26,
        height: text.height + outer * 0.1,
      ),
      Radius.circular(outer * 0.2),
    );
    canvas
      ..drawRRect(box, _outline(outer * 0.1))
      ..drawRRect(box, mark);
    text.paint(canvas, center - text.size.center(Offset.zero));
    text.dispose();
  }

  Path _star(Offset center, double radius) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        center +
            Offset.fromDirection(
              -math.pi / 2 + i * math.pi / 5,
              i.isEven ? radius : radius * 0.45,
            ),
    ], true);

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.isThin != isThin ||
      old.stars != stars ||
      old.plate != plate ||
      old.isUpsideDown != isUpsideDown ||
      old.colors != colors ||
      old.background != background ||
      old.plateStyle != plateStyle;
}
