import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_look.dart';

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF111111);
const _shade = Color(0x40000000);

Paint _line(Color color, double width, {StrokeCap cap = StrokeCap.round}) =>
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = cap
      ..strokeJoin = StrokeJoin.round;

/// The pitch at the bottom of the profile card, in the way of each look. Its top
/// [edge] is grass, boards or a line that stand out over the ground.
class PitchGroundPainter extends CustomPainter {
  const PitchGroundPainter(this.look);

  final AppLook look;

  static const edge = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    switch (look) {
      case AppLook.stickers:
        _stickers(canvas, size);
      case AppLook.stands:
        _stands(canvas, size);
      case AppLook.buttons:
        _buttons(canvas, size);
      case AppLook.comic:
        _comic(canvas, size);
      case AppLook.arcade:
        _arcade(canvas, size);
      case AppLook.calm:
        _calm(canvas, size);
    }
  }

  static void _rect(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    Color color,
  ) => canvas.drawRect(
    Rect.fromLTWH(x, y, width, height),
    Paint()..color = color,
  );

  /// Blades from [top] down to the bottom, every third one tall.
  static Path _blades(Size size, double top) {
    const width = 12.0;
    final path = Path()
      ..moveTo(-width, size.height + 9)
      ..lineTo(-width, top);
    var i = 0;
    for (var x = -width; x < size.width + width; x += width) {
      path
        ..lineTo(x + width / 2, top - (i++ % 3 == 0 ? 5 : 9))
        ..lineTo(x + width, top);
    }
    return path
      ..lineTo(size.width + width * 2, size.height + 9)
      ..close();
  }

  /// Cut out with a white edge.
  static void _stickers(Canvas canvas, Size size) {
    canvas
      ..drawPath(_blades(size, 11), _line(_white, 6))
      ..drawPath(_blades(size, 13), Paint()..color = const Color(0xFF1F7F42));
    for (var x = 48.0; x < size.width; x += 96) {
      _rect(canvas, x, 14, 48, size.height, const Color(0xFF1A7039));
    }
  }

  /// Boards along the line, in front of the crowd.
  static void _stands(Canvas canvas, Size size) {
    const night = Color(0xFF0E2A33);
    const board = 80.0;
    _rect(canvas, 0, 14, size.width, size.height, const Color(0xFF1D6E52));
    final stripe = Paint()..color = const Color(0xFF185F47);
    for (var x = 40.0; x < size.width + 40; x += board) {
      canvas.drawPath(
        Path()
          ..moveTo(x, 14)
          ..lineTo(x + 40, 14)
          ..lineTo(x + 20, size.height)
          ..lineTo(x - 20, size.height)
          ..close(),
        stripe,
      );
    }
    var isCream = true;
    for (var x = 0.0; x < size.width; x += board) {
      final color = isCream ? const Color(0xFFFFE6A8) : const Color(0xFFFF7D5E);
      _rect(canvas, x, 0, board, 14, color);
      _rect(canvas, x, 0, 2, 14, night);
      _rect(canvas, x + (isCream ? 14 : 18), 5, isCream ? 22 : 10, 4, night);
      _rect(canvas, x + (isCream ? 42 : 34), 5, isCream ? 10 : 28, 4, night);
      isCream = !isCream;
    }
    _rect(canvas, 0, 14, size.width, 4, _shade);
  }

  /// The wooden edge of the table, then the felt.
  static void _buttons(Canvas canvas, Size size) {
    _rect(canvas, 0, 13, size.width, size.height, const Color(0xFF0F4A26));
    for (var x = 60.0; x < size.width; x += 120) {
      _rect(canvas, x, 13, 60, size.height, const Color(0x0CFFFFFF));
    }
    _rect(canvas, 0, 1, size.width, 12, const Color(0xFF8A4B1F));
    _rect(canvas, 0, 1, size.width, 3, const Color(0xFFB8743C));
    final grain = Path()..moveTo(0, 8);
    for (var x = 0.0; x < size.width; x += 120) {
      grain
        ..quadraticBezierTo(x + 30, 5, x + 60, 8)
        ..quadraticBezierTo(x + 90, 11, x + 120, 8);
    }
    canvas.drawPath(grain, _line(const Color(0x805A2C0C), 1.5));
    _rect(canvas, 0, 13, size.width, 5, _shade);
  }

  static void _comic(Canvas canvas, Size size) {
    final grass = Path()..moveTo(-24, size.height + 9);
    for (var x = -24.0; x < size.width + 24; x += 24) {
      grass
        ..lineTo(x, 12)
        ..lineTo(x + 6, 3)
        ..lineTo(x + 10, 11)
        ..lineTo(x + 17, 2);
    }
    grass
      ..lineTo(size.width + 24, size.height + 9)
      ..close();
    canvas
      ..drawPath(grass, Paint()..color = const Color(0xFF1C7A43))
      ..drawPath(grass, _line(_black, 4));
    final dot = Paint()..color = const Color(0xFF12602F);
    for (var x = 6.0; x < size.width + 6; x += 24) {
      for (final (dx, up, radius) in [
        (0.0, 4.0, 4.0),
        (12.0, 12.0, 3.2),
        (0.0, 20.0, 2.4),
        (12.0, 28.0, 1.6),
      ]) {
        canvas.drawCircle(Offset(x + dx, size.height - up), radius, dot);
      }
    }
  }

  static void _arcade(Canvas canvas, Size size) {
    const violet = Color(0xFF2B1A78);
    const shadow = Color(0xFF0B8F5C);
    _rect(canvas, 0, 12, size.width, size.height, const Color(0xFF120C2C));
    for (var x = 0.0; x < size.width; x += 48) {
      _rect(canvas, x, 43, 48, 2, violet);
      _rect(canvas, x, 44, 2, size.height, violet);
      _rect(canvas, x + 23, 44, 2, size.height, violet);
      for (final (dx, top) in [
        (0.0, 4.0),
        (8.0, 8.0),
        (16.0, 12.0),
        (24.0, 4.0),
        (32.0, 8.0),
        (40.0, 12.0),
      ]) {
        _rect(canvas, x + dx, top, 8.5, 20 - top, const Color(0xFF5CF2A0));
      }
      _rect(canvas, x, 20, 8, 4, shadow);
      _rect(canvas, x + 16, 16, 12, 4, shadow);
      _rect(canvas, x + 36, 20, 8, 4, shadow);
    }
  }

  static void _calm(Canvas canvas, Size size) {
    _rect(canvas, 0, 12, size.width, size.height, const Color(0xFF5C1230));
    _rect(canvas, 0, 11, size.width, 1.5, const Color(0xFFE3C27E));
  }

  @override
  bool shouldRepaint(PitchGroundPainter old) => old.look != look;
}

/// A goal seen from its side, open towards the ball that comes from the left.
class PitchGoalPainter extends CustomPainter {
  const PitchGoalPainter(this.look);

  final AppLook look;

  static const _canvas = 60.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _canvas);
    if (look == AppLook.arcade) return _arcade(canvas);
    final (color, width, netColor) = switch (look) {
      AppLook.stands => (const Color(0xFFFFE6A8), 4.0, const Color(0xFFFFE6A8)),
      AppLook.buttons => (const Color(0xFFE6B93C), 4.5, _white),
      AppLook.calm => (const Color(0xFFE3C27E), 2.2, const Color(0xFFE3C27E)),
      AppLook.comic => (_white, 4.0, _white),
      _ => (_white, 4.5, _white),
    };
    final side = Path()
      ..addPolygon(const [
        Offset(17, 12),
        Offset(35, 12),
        Offset(55, 57),
        Offset(17, 57),
      ], true);
    final top = Path()
      ..addPolygon(const [
        Offset(17, 12),
        Offset(7, 4),
        Offset(24, 4),
        Offset(35, 12),
      ], true);
    final net = _line(netColor.withValues(alpha: 0.7), 1.5);
    final mesh = _line(netColor.withValues(alpha: 0.55), 1.2);
    canvas
      ..drawPath(side, Paint()..color = const Color(0x21FFFFFF))
      ..drawPath(top, Paint()..color = const Color(0x21FFFFFF))
      ..drawPath(side, net)
      ..drawPath(top, net);
    for (final (from, to) in const [
      (Offset(22, 12), Offset(27, 57)),
      (Offset(28, 12), Offset(38, 57)),
      (Offset(17, 23), Offset(40, 23)),
      (Offset(17, 34), Offset(45, 34)),
      (Offset(17, 46), Offset(50, 46)),
      (Offset(12, 8), Offset(30, 8)),
    ]) {
      canvas.drawLine(from, to, mesh);
    }
    final frame = Path()
      ..moveTo(7, 45)
      ..lineTo(7, 4)
      ..lineTo(17, 12)
      ..lineTo(17, 57);
    if (look == AppLook.comic) {
      canvas
        ..drawPath(side, _line(_black, 9))
        ..drawPath(frame, _line(_black, 9))
        ..drawPath(side, _line(_white, 3));
    }
    canvas.drawPath(frame, _line(color, width));
  }

  static void _arcade(Canvas canvas) {
    const count = 14;
    const pixel = _canvas / count;
    final post = Paint()
      ..color = _white
      ..isAntiAlias = false;
    final net = Paint()
      ..color = const Color(0xFF6FE3F5)
      ..isAntiAlias = false;
    for (var y = 0; y < count; y++) {
      final last = y < 2 ? 9 : 9 + y ~/ 3;
      for (var x = 0; x <= last; x++) {
        final isPost = y == 0 || x == 0 || x == last;
        if (!isPost && (x + y).isOdd) continue;
        canvas.drawRect(
          Rect.fromLTWH(x * pixel, y * pixel, pixel, pixel),
          isPost ? post : net,
        );
      }
    }
  }

  @override
  bool shouldRepaint(PitchGoalPainter old) => old.look != look;
}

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
    final rest = _line(color, width, cap: StrokeCap.butt);
    for (var x = 0.0; x + dash <= size.width; x += step) {
      if (x < ball) continue;
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), rest);
    }
    // There the ball eats the dots.
    if (look == AppLook.arcade || ball <= 0) return;
    canvas.drawLine(
      Offset(0, y),
      Offset(ball.clamp(0, size.width), y),
      _line(look == AppLook.calm ? color : _white, width + 1),
    );
  }

  @override
  bool shouldRepaint(PitchTrackPainter old) =>
      old.look != look || old.ball != ball;
}
