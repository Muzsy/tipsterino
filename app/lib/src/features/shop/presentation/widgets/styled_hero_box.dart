import 'dart:math';

import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_palette.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../../domain/shop.dart';

/// A hero box with a card and a celebration from the shop behind its content.
///
/// The celebration plays once and stays as it ended; with animations switched off
/// only its end is shown. Everything is drawn faintly in the colours of the look,
/// so the text above stays readable.
class StyledHeroBox extends StatefulWidget {
  const StyledHeroBox({
    super.key,
    this.card,
    this.celebration,
    required this.child,
  });

  final ShopProduct? card;
  final ShopProduct? celebration;
  final Widget child;

  @override
  State<StyledHeroBox> createState() => _StyledHeroBoxState();
}

class _StyledHeroBoxState extends State<StyledHeroBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
  }

  void _play() {
    if (widget.celebration == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 1;
    } else {
      _progress.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    _play();
  }

  @override
  void didUpdateWidget(StyledHeroBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.celebration != widget.celebration) _play();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledHeroBox(:card, :celebration) = widget;
    final palette = AppSkin.of(context).palette;
    return HeroBox(
      background: card == null && celebration == null
          ? null
          : CustomPaint(
              painter: card == null ? null : _CardPainter(card, palette),
              foregroundPainter: celebration == null
                  ? null
                  : _CelebrationPainter(celebration, palette, _progress),
            ),
      child: widget.child,
    );
  }
}

class _CardPainter extends CustomPainter {
  const _CardPainter(this.card, this.palette);

  final ShopProduct card;
  final LookPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final faint = Paint()..color = palette.onHero.withValues(alpha: 0.12);
    switch (card) {
      case ShopProduct.cardNight:
        // A row of lamps on two masts with their beams, and stars.
        for (final side in [1, -1]) {
          final x = side == 1 ? 18.0 : width - 18;
          for (final reach in [0.35, 0.7]) {
            canvas.drawPath(
              Path()
                ..moveTo(x, 14)
                ..lineTo(x + side * width * reach, height)
                ..lineTo(x + side * width * (reach - 0.16), height)
                ..close(),
              faint,
            );
          }
          for (var lamp = -1; lamp <= 1; lamp++) {
            canvas.drawCircle(
              Offset(x + lamp * 8, 12),
              3,
              Paint()..color = palette.heroFigure.withValues(alpha: 0.7),
            );
          }
        }
        final random = Random(7);
        final star = Paint()..color = palette.onHero.withValues(alpha: 0.35);
        for (var i = 0; i < 24; i++) {
          canvas.drawCircle(
            Offset(
              random.nextDouble() * width,
              random.nextDouble() * height * 0.6,
            ),
            0.8 + random.nextDouble() * 1.4,
            star,
          );
        }
      case ShopProduct.cardDerby:
        // The stripes of the two sides meet in the middle.
        for (var x = 0.0; x < width / 2 + height; x += 32) {
          for (final side in [1, -1]) {
            final start = side == 1 ? 0.0 : width;
            canvas
              ..save()
              ..clipRect(
                Rect.fromLTWH(side == 1 ? 0 : width / 2, 0, width / 2, height),
              )
              ..drawPath(
                Path()
                  ..moveTo(start + side * x, 0)
                  ..lineTo(start + side * (x + 16), 0)
                  ..lineTo(start + side * (x + 16 - height / 2), height)
                  ..lineTo(start + side * (x - height / 2), height)
                  ..close(),
                faint,
              )
              ..restore();
          }
        }
      case _:
        // The rays of the final around the score, in a frame.
        final center = Offset(width / 2, height * 0.35);
        final radius = width + height;
        for (var i = 0; i < 16; i++) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: radius),
            i * pi / 8,
            pi / 16,
            true,
            faint,
          );
        }
        canvas.drawRect(
          (Offset.zero & size).deflate(6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = palette.heroFigure.withValues(alpha: 0.6),
        );
    }
  }

  @override
  bool shouldRepaint(_CardPainter old) =>
      old.card != card || old.palette != palette;
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter(this.celebration, this.palette, this.progress)
    : super(repaint: progress);

  final ShopProduct celebration;
  final LookPalette palette;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    final colors = [palette.heroFigure, palette.onHero, palette.accent];
    final random = Random(3);
    final t = progress.value;
    switch (celebration) {
      case ShopProduct.celebrationConfetti:
        // Falls and stays on the ground.
        for (var i = 0; i < 90; i++) {
          final x = random.nextDouble() * width;
          final delay = random.nextDouble() * 0.5;
          final fall = ((t - delay) / 0.5).clamp(0.0, 1.0);
          final ground = height - 3 - random.nextDouble() * 10;
          final turn = random.nextDouble() * pi;
          final paint = Paint()
            ..color = colors[i % 3].withValues(alpha: fall == 1 ? 0.8 : 0.55);
          if (fall == 0) continue;
          canvas
            ..save()
            ..translate(
              x + sin(fall * 9 + turn) * 8 * (1 - fall),
              ground * fall,
            )
            ..rotate(turn + fall * 6)
            ..drawRect(const Rect.fromLTWH(-3, -1.5, 6, 3), paint)
            ..restore();
        }
      case ShopProduct.celebrationFireworks:
        // One after the other; the last sparks stay faintly in the sky.
        for (var i = 0; i < 6; i++) {
          final center = Offset(
            width * (0.1 + 0.8 * ((i * 0.37) % 1)),
            height * (0.12 + 0.35 * random.nextDouble()),
          );
          final life = ((t - i * 0.13) / 0.35).clamp(0.0, 1.0);
          if (life == 0) continue;
          final reach = 14 + 34 * Curves.easeOut.transform(life);
          final paint = Paint()
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..color = colors[i % 3].withValues(alpha: 0.7 - 0.45 * life);
          for (var ray = 0; ray < 14; ray++) {
            final direction = Offset.fromDirection(ray * pi / 7);
            canvas.drawLine(
              center + direction * reach * 0.6,
              center + direction * reach,
              paint,
            );
          }
        }
      case _:
        // Scarves rise at the bottom, held high, and stay there.
        final up = Curves.easeOut.transform((t / 0.3).clamp(0.0, 1.0));
        const scarf = 56.0;
        final count = (width / (scarf + 8)).floor();
        final gap = (width - count * scarf) / (count + 1);
        for (var i = 0; i < count; i++) {
          final wave = t == 1 ? 0.0 : sin(t * 30 + i) * 3;
          final top = height - up * 18 + wave;
          final left = gap + i * (scarf + gap);
          for (var stripe = 0; stripe < 7; stripe++) {
            canvas.drawRect(
              Rect.fromLTWH(left + stripe * scarf / 7, top, scarf / 7, 10),
              Paint()..color = colors[stripe % 2].withValues(alpha: 0.7),
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(_CelebrationPainter old) =>
      old.celebration != celebration || old.palette != palette;
}
