import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_palette.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../../domain/cup.dart';
import 'trophy_picture.dart';

/// The trophy in the light, with what there is to say about it below.
class CupStage extends ConsumerWidget {
  const CupStage({
    super.key,
    required this.trophy,
    this.engraving = '',
    this.isWon = false,
    this.winners = const [],
    required this.children,
  });

  final CupTrophy trophy;
  final String engraving;

  /// Confetti for a finished cup.
  final bool isWon;

  /// The shirts of the first two stand beside the trophy.
  final List<FriendProfile> winners;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shirts = [
      for (final winner in winners)
        if (ref.watch(shirtProvider(winner.id)).valueOrNull case final shirt?)
          ShirtPicture(shirt, name: winner.nickname, width: 88),
    ];
    return HeroBox(
      background: CustomPaint(
        painter: _StagePainter(AppSkin.of(context).palette, hasConfetti: isWon),
      ),
      child: Column(
        spacing: 8,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (shirts.length > 1) shirts[1],
              // Smaller only where the shirts leave no place for it.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TrophyPicture(trophy, engraving: engraving),
                ),
              ),
              if (shirts.isNotEmpty) shirts.first,
            ],
          ),
          ...children,
        ],
      ),
    );
  }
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
