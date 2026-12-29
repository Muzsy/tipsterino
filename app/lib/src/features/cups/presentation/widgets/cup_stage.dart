import 'dart:math';

import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_palette.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../../domain/cup.dart';
import 'trophy_picture.dart';

/// The trophy in the light, with what there is to say about it below.
class CupStage extends StatelessWidget {
  const CupStage({
    super.key,
    required this.trophy,
    this.engraving = '',
    this.isWon = false,
    required this.children,
  });

  final CupTrophy trophy;
  final String engraving;

  /// Confetti for a finished cup.
  final bool isWon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => HeroBox(
    background: CustomPaint(
      painter: _StagePainter(AppSkin.of(context).palette, hasConfetti: isWon),
    ),
    child: Column(
      spacing: 8,
      children: [
        TrophyPicture(trophy, engraving: engraving),
        ...children,
      ],
    ),
  );
}

class _StagePainter extends CustomPainter {
  const _StagePainter(this.palette, {required this.hasConfetti});

  final LookPalette palette;
  final bool hasConfetti;

  static const _rays = 14;

  @override
  void paint(Canvas canvas, Size size) {
    // The middle of the trophy.
    final center = Offset(size.width / 2, 90);
    final ray = Paint()..color = palette.onHero.withValues(alpha: 0.07);
    final reach = size.longestSide * 1.5;
    for (var i = 0; i < _rays; i++) {
      final angle = 2 * pi * i / _rays;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(
            center.dx + reach * cos(angle),
            center.dy + reach * sin(angle),
          )
          ..lineTo(
            center.dx + reach * cos(angle + pi / _rays),
            center.dy + reach * sin(angle + pi / _rays),
          )
          ..close(),
        ray,
      );
    }
    if (!hasConfetti) return;
    // The same every time, and only beside the trophy.
    final random = Random(7);
    final colors = [palette.heroFigure, palette.accent, palette.onHero];
    for (var i = 0; i < 26; i++) {
      final side = random.nextDouble() * (size.width / 2 - 80);
      canvas
        ..save()
        ..translate(
          i.isEven ? side : size.width - side,
          random.nextDouble() * 170,
        )
        ..rotate(random.nextDouble() * pi)
        ..drawRect(
          const Rect.fromLTWH(-3, -5, 6, 10),
          Paint()..color = colors[i % colors.length],
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_StagePainter old) =>
      old.palette != palette || old.hasConfetti != hasConfetti;
}
