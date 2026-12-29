import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';

/// The background of a challenge card.
class ChallengeCardPainter extends CustomPainter {
  const ChallengeCardPainter(this.card);

  final ShopProduct card;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = CardColors.of(card);
    if (colors == null) return;
    final Size(:width, :height) = size;
    final area = Offset.zero & size;
    final faint = Paint()..color = colors.onBack.withValues(alpha: 0.1);
    switch (card) {
      case ShopProduct.cardNight:
        _fill(canvas, area, colors.back);
        final random = Random(7);
        for (var i = 0; i < 30; i++) {
          canvas.drawCircle(
            Offset(
              random.nextDouble() * width,
              random.nextDouble() * height * 0.6,
            ),
            0.8 + random.nextDouble() * 1.4,
            Paint()..color = colors.onBack.withValues(alpha: 0.6),
          );
        }
        // The pitch in stripes, wider towards the viewer.
        final top = height * 0.74;
        canvas.drawRect(
          Rect.fromLTRB(0, top, width, height),
          Paint()..color = colors.detail,
        );
        for (var i = -4; i < 4; i++) {
          canvas.drawPath(
            Path()
              ..moveTo(width / 2 + i * width * 0.16, top)
              ..lineTo(width / 2 + (i + 0.5) * width * 0.16, top)
              ..lineTo(width / 2 + (i + 0.5) * width * 0.3, height)
              ..lineTo(width / 2 + i * width * 0.3, height)
              ..close(),
            faint,
          );
        }
        // Two masts with their lamps and beams.
        for (final side in [1, -1]) {
          final x = side == 1 ? 20.0 : width - 20;
          for (final reach in [0.45, 0.85]) {
            canvas.drawPath(
              Path()
                ..moveTo(x, 14)
                ..lineTo(x + side * width * reach, height)
                ..lineTo(x + side * width * (reach - 0.25), height)
                ..close(),
              Paint()..color = colors.figure.withValues(alpha: 0.12),
            );
          }
          canvas.drawRect(
            Rect.fromLTRB(x - 1.5, 14, x + 1.5, top),
            Paint()..color = colors.onBack.withValues(alpha: 0.35),
          );
          for (var lamp = 0; lamp < 6; lamp++) {
            final center = Offset(x + (lamp % 3 - 1) * 9, 9 + lamp ~/ 3 * 9);
            canvas
              ..drawCircle(
                center,
                6,
                Paint()..color = colors.figure.withValues(alpha: 0.3),
              )
              ..drawCircle(center, 3.2, Paint()..color = colors.figure);
          }
        }
      case ShopProduct.cardDerby:
        // The colours of the two sides meet along a slanting line.
        final lean = height * 0.18;
        final left = Path()
          ..moveTo(0, 0)
          ..lineTo(width / 2 + lean, 0)
          ..lineTo(width / 2 - lean, height)
          ..lineTo(0, height)
          ..close();
        canvas
          ..drawRect(area, Paint()..color = colors.back.last)
          ..drawPath(left, Paint()..color = colors.back.first);
        final stripe = Paint()..color = colors.detail.withValues(alpha: 0.2);
        for (final isLeft in [true, false]) {
          canvas.save();
          canvas.clipPath(
            isLeft
                ? left
                : Path.combine(
                    PathOperation.difference,
                    Path()..addRect(area),
                    left,
                  ),
          );
          for (var x = -height; x < width + height; x += 36) {
            final slant = isLeft ? height / 2 : -height / 2;
            canvas.drawPath(
              Path()
                ..moveTo(x + slant, 0)
                ..lineTo(x + slant + 18, 0)
                ..lineTo(x - slant + 18, height)
                ..lineTo(x - slant, height)
                ..close(),
              stripe,
            );
          }
          canvas.restore();
        }
        canvas.drawLine(
          Offset(width / 2 + lean, 0),
          Offset(width / 2 - lean, height),
          Paint()
            ..strokeWidth = 4
            ..color = colors.figure.withValues(alpha: 0.55),
        );
      case _:
        // The rays of the final around the score, in a golden frame.
        _fill(canvas, area, colors.back);
        final center = Offset(width / 2, height * 0.35);
        for (var i = 0; i < 16; i++) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: width + height),
            i * pi / 8,
            pi / 16,
            true,
            Paint()..color = colors.detail.withValues(alpha: 0.2),
          );
        }
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..color = colors.figure;
        canvas
          ..drawRect(area.deflate(6), line..strokeWidth = 2.5)
          ..drawRect(area.deflate(11), line..strokeWidth = 1);
        for (final corner in [
          const Offset(8, 8),
          Offset(width - 8, 8),
          Offset(8, height - 8),
          Offset(width - 8, height - 8),
        ]) {
          _star(canvas, corner, 8, Paint()..color = colors.figure);
        }
    }
  }

  void _fill(Canvas canvas, Rect area, List<Color> colors) => canvas.drawRect(
    area,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(area),
  );

  void _star(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final point =
          center +
          Offset.fromDirection(
            i * pi / 5 - pi / 2,
            i.isEven ? radius : radius * 0.45,
          );
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(ChallengeCardPainter old) => old.card != card;
}

/// A celebration at a moment between 0 and 1. In the end little is left of it in
/// the middle, where the text is.
class CelebrationPainter extends CustomPainter {
  CelebrationPainter(this.celebration, this.progress)
    : super(repaint: progress);

  final ShopProduct celebration;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final random = Random(3);
    final t = progress.value;
    switch (celebration) {
      case ShopProduct.celebrationConfetti:
        // Falls and stays on the ground.
        for (var i = 0; i < 120; i++) {
          final x = random.nextDouble() * width;
          final delay = random.nextDouble() * 0.5;
          final fall = ((t - delay) / 0.5).clamp(0.0, 1.0);
          final ground = height - 3 - random.nextDouble() * 12;
          final turn = random.nextDouble() * pi;
          if (fall == 0) continue;
          canvas
            ..save()
            ..translate(
              x + sin(fall * 9 + turn) * 8 * (1 - fall),
              ground * fall,
            )
            ..rotate(turn + fall * 6)
            ..drawRect(
              const Rect.fromLTWH(-4, -2, 8, 4),
              Paint()..color = partyColors[i % partyColors.length],
            )
            ..restore();
        }
      case ShopProduct.celebrationFireworks:
        // One after the other; the last sparks stay faintly in the sky.
        for (var i = 0; i < 6; i++) {
          final center = Offset(
            width * (0.1 + 0.8 * ((i * 0.37) % 1)),
            height * (0.15 + 0.4 * random.nextDouble()),
          );
          final life = ((t - i * 0.13) / 0.35).clamp(0.0, 1.0);
          if (life == 0) continue;
          final reach = 14 + 34 * Curves.easeOut.transform(life);
          final color = partyColors[i % partyColors.length];
          final paint = Paint()
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = color.withValues(alpha: 1 - 0.75 * life * life);
          for (var ray = 0; ray < 14; ray++) {
            final direction = Offset.fromDirection(ray * pi / 7);
            canvas
              ..drawLine(
                center + direction * reach * 0.55,
                center + direction * reach,
                paint,
              )
              ..drawCircle(center + direction * reach * 0.3, 1.5, paint);
          }
        }
      case _:
        // Scarves rise at the bottom, held high, and stay there.
        final up = Curves.easeOut.transform((t / 0.3).clamp(0.0, 1.0));
        const scarf = 56.0;
        final count = max(1, (width / (scarf + 8)).floor());
        final gap = (width - count * scarf) / (count + 1);
        for (var i = 0; i < count; i++) {
          final wave = t == 1 ? 0.0 : sin(t * 30 + i) * 3;
          final top = height - up * 22 + wave;
          final left = gap + i * (scarf + gap);
          final main = partyColors[i % (partyColors.length - 1)];
          for (var stripe = 0; stripe < 7; stripe++) {
            canvas.drawRect(
              Rect.fromLTWH(left + stripe * scarf / 7, top, scarf / 7, 14),
              Paint()..color = stripe.isEven ? main : partyColors.last,
            );
          }
          // The fringes at both ends.
          for (var thread = 0; thread < 4; thread++) {
            final y = top + 2 + thread * 3.4;
            final paint = Paint()
              ..strokeWidth = 1.6
              ..color = main;
            canvas
              ..drawLine(Offset(left - 4, y), Offset(left, y), paint)
              ..drawLine(
                Offset(left + scarf, y),
                Offset(left + scarf + 4, y),
                paint,
              );
          }
        }
    }
  }

  @override
  bool shouldRepaint(CelebrationPainter old) => old.celebration != celebration;
}
