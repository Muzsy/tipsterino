import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';

/// The crest of a team of friends, for a hero box. The name has to be beside it
/// as text.
class TeamCrest extends StatelessWidget {
  const TeamCrest(this.crest, {super.key, this.size = 48});

  /// Null for the plain one with a ball, in the colours of the look.
  final ShopProduct? crest;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final colors =
        crestColors(crest) ??
        (light: palette.onHero, dark: palette.onHero, figure: palette.hero);
    return ExcludeSemantics(
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: CustomPaint(
          painter: _ShieldPainter(colors, edge: palette.onHero),
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              switch (crest) {
                ShopProduct.crestFire => Icons.local_fire_department,
                ShopProduct.crestBolt => Icons.bolt,
                ShopProduct.crestPaw => Icons.pets,
                ShopProduct.crestRocket => Icons.rocket_launch,
                ShopProduct.crestAnchor => Icons.anchor,
                _ => Icons.sports_soccer,
              },
              size: size * 0.5,
              color: colors.figure,
            ),
          ),
        ),
      ),
    );
  }
}

/// A shield in two halves with an edge that stands out from any box.
class _ShieldPainter extends CustomPainter {
  const _ShieldPainter(this.colors, {required this.edge});

  final CrestColors colors;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    final shield = Path()
      ..moveTo(12 * unit, 1 * unit)
      ..lineTo(21 * unit, 4.5 * unit)
      ..lineTo(21 * unit, 11.5 * unit)
      ..cubicTo(
        21 * unit,
        17 * unit,
        17 * unit,
        21.5 * unit,
        12 * unit,
        23 * unit,
      )
      ..cubicTo(
        7 * unit,
        21.5 * unit,
        3 * unit,
        17 * unit,
        3 * unit,
        11.5 * unit,
      )
      ..lineTo(3 * unit, 4.5 * unit)
      ..close();
    canvas
      ..drawPath(shield, Paint()..color = colors.light)
      ..save()
      ..clipPath(shield)
      ..drawRect(
        Rect.fromLTRB(12 * unit, 0, size.width, size.height),
        Paint()..color = colors.dark,
      )
      ..restore()
      ..drawPath(
        shield,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.5 * unit
          ..color = edge,
      );
  }

  @override
  bool shouldRepaint(_ShieldPainter old) =>
      old.colors != colors || old.edge != edge;
}
