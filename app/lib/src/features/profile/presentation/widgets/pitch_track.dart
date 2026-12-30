import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_look.dart';

/// The way of the ball: what it has done is a full line, the rest is dashed.
class PitchTrackPainter extends CustomPainter {
  const PitchTrackPainter(this.look, {required this.ball});

  final AppLook look;

  /// Where the middle of the ball is.
  final double ball;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final (color, width, dash, step) = switch (look) {
      AppLook.arcade => (const Color(0xFFFFE08A), 5.0, 5.0, 16.0),
      AppLook.calm => (const Color(0xFFE3C27E), 2.0, 4.0, 10.0),
      _ => (const Color(0xBFFFFFFF), 3.0, 7.0, 14.0),
    };
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..strokeWidth = width;
    final rest = line(color, width);
    for (var x = 0.0; x + dash <= size.width; x += step) {
      if (x < ball) continue;
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), rest);
    }
    // There the ball eats the dots.
    if (look == AppLook.arcade || ball <= 0) return;
    canvas.drawLine(
      Offset(0, y),
      Offset(ball.clamp(0, size.width), y),
      line(look == AppLook.calm ? color : const Color(0xFFFFFFFF), width + 1)
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(PitchTrackPainter old) =>
      old.look != look || old.ball != ball;
}
