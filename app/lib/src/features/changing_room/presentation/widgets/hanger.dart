import 'package:flutter/material.dart';

/// A clothes hanger of bent wire, or a boxy one.
class Hanger extends StatelessWidget {
  const Hanger({
    super.key,
    required this.color,
    required this.strokeWidth,
    this.isBoxy = false,
    required this.width,
  });

  final Color color;

  /// On a hanger 150 wide.
  final double strokeWidth;
  final bool isBoxy;
  final double width;

  static const _size = Size(150, 52);

  static double heightFor(double width) => width * _size.height / _size.width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, heightFor(width)),
    painter: _HangerPainter(color, strokeWidth, isBoxy: isBoxy),
  );
}

class _HangerPainter extends CustomPainter {
  const _HangerPainter(this.color, this.strokeWidth, {required this.isBoxy});

  final Color color;
  final double strokeWidth;
  final bool isBoxy;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(66, 10)
      ..quadraticBezierTo(66, 3, 74, 3)
      ..cubicTo(84, 3, 86, 14, 75, 17)
      ..lineTo(75, 24)
      ..moveTo(18, 50)
      ..lineTo(75, 24)
      ..lineTo(132, 50);
    canvas
      ..scale(size.width / Hanger._size.width)
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = isBoxy ? StrokeCap.square : StrokeCap.round
          ..strokeJoin = isBoxy ? StrokeJoin.miter : StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_HangerPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.isBoxy != isBoxy;
}
