import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/scene_ink.dart';

/// An open pot with paint running down its side.
class PaintPot extends StatelessWidget {
  const PaintPot(this.colors, {super.key, this.width = 44});

  /// More than one are beside each other.
  final List<Color> colors;
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 52 / 48),
    painter: _PotPainter(colors),
  );
}

class _PotPainter extends CustomPainter {
  const _PotPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    final line = Paint()
      ..color = SceneInk.step
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final pot = Path()
      ..moveTo(7, 16)
      ..lineTo(7, 44)
      ..quadraticBezierTo(7, 50, 24, 50)
      ..quadraticBezierTo(41, 50, 41, 44)
      ..lineTo(41, 16)
      ..close();
    const top = Rect.fromLTRB(7, 9.5, 41, 22.5);
    final paint = Paint();
    if (colors case [final color]) {
      paint.color = color;
    } else {
      paint.shader = LinearGradient(colors: colors).createShader(top);
    }
    final drops = Path()
      ..moveTo(9, 18)
      ..quadraticBezierTo(12, 34, 16, 32)
      ..quadraticBezierTo(20, 30, 21, 24)
      ..quadraticBezierTo(24, 40, 29, 38)
      ..quadraticBezierTo(34, 36, 31, 23)
      ..quadraticBezierTo(38, 26, 39, 18)
      ..quadraticBezierTo(24, 26, 9, 18)
      ..close();
    canvas
      ..drawPath(pot, Paint()..color = SceneInk.silver)
      ..drawPath(pot, line)
      ..drawOval(top, paint)
      ..drawOval(top, line)
      ..drawPath(drops, paint);
  }

  @override
  bool shouldRepaint(_PotPainter old) => old.colors != colors;
}
