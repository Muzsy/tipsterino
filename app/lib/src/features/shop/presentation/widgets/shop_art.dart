import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';

/// The background of a challenge card, or the plain stage of a celebration.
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
      case ShopProduct.cardFinal:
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
      case ShopProduct.cardCrowd:
        // Flares light up their smoke above the crowd and its flags.
        _fill(canvas, area, colors.back);
        const dark = Color(0xFF05060F);
        final random = Random(4);
        for (final (x, y) in [
          (0.05, 0.64),
          (0.35, 0.66),
          (0.65, 0.66),
          (0.95, 0.64),
        ]) {
          final hand = Offset(x * width, y * height);
          for (var i = 0; i < 9; i++) {
            final up = i / 9;
            paintGlow(
              canvas,
              hand +
                  Offset(
                    (random.nextDouble() - 0.35) * 46 * up,
                    -height * 0.75 * up,
                  ),
              height * (0.14 + 0.2 * up),
              Color.lerp(
                colors.detail,
                colors.back.last,
                up * 0.8,
              )!.withValues(alpha: 0.34 * (1 - up * 0.6)),
            );
          }
          canvas.drawLine(
            hand,
            Offset(hand.dx, height),
            Paint()
              ..strokeWidth = 2.5
              ..color = dark,
          );
          paintGlow(canvas, hand, height * 0.12, colors.figure);
          paintGlow(canvas, hand, height * 0.045, colors.onBack);
        }
        // Away from the score where that is close.
        final flight = width < 240 ? -1 : 1;
        for (final side in [1, -1]) {
          final pole = Offset(width * (side == 1 ? 0.24 : 0.76), height * 0.3);
          Offset edge(int i, double drop) =>
              pole +
              Offset(
                side * flight * i * width * 0.008,
                drop + sin(i * 0.7) * 3 + i * 0.4,
              );
          canvas
            ..drawPath(
              Path()..addPolygon([
                for (var i = 0; i <= 12; i++) edge(i, 0),
                for (var i = 12; i >= 0; i--) edge(i, 22),
              ], true),
              Paint()..color = side == 1 ? colors.detail : colors.figure,
            )
            ..drawLine(
              pole - const Offset(0, 4),
              Offset(pole.dx, height),
              Paint()
                ..strokeWidth = 2.2
                ..color = dark,
            );
        }
        paintCrowd(canvas, size);
      case _:
        _fill(canvas, area, colors.back);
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

/// Light that gets weaker away from [center].
void paintGlow(Canvas canvas, Offset center, double radius, Color color) {
  if (radius <= 0 || color.a <= 0) return;
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..blendMode = BlendMode.plus
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
  );
}

/// Heads and arms along the bottom. They wave as [seconds] pass.
void paintCrowd(Canvas canvas, Size size, {double seconds = 0}) {
  final Size(:width, :height) = size;
  final random = Random(8);
  final dark = Paint()..color = const Color(0xFF05060F);
  final count = (width / 9).ceil();
  for (var i = 0; i <= count; i++) {
    final x = i * width / count;
    final head = height - 5 - random.nextDouble() * 5;
    canvas
      ..drawCircle(Offset(x, head), 4.2, dark)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x - 6.5, head + 3, x + 6.5, height + 6),
          const Radius.circular(5),
        ),
        dark,
      );
    if (random.nextDouble() > 0.45) continue;
    // Arms in the air.
    final arm = Paint()
      ..color = dark.color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final wave = sin(seconds * 6 + i) * 1.5;
    for (final side in [1, -1]) {
      canvas.drawLine(
        Offset(x + side * 5, head + 6),
        Offset(x + side * 7 + wave, head - 8),
        arm,
      );
    }
  }
}
