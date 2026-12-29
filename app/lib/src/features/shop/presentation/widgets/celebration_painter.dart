import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';
import 'shop_art.dart';

/// Draws a celebration at a moment of [progress], from 0 to 1. Every spark and
/// piece of paper has its own path, worked out from the time alone, so a moment
/// always looks the same. In the end little is left behind the text.
class CelebrationPainter extends CustomPainter {
  CelebrationPainter(this.celebration, this.progress)
    : super(repaint: progress);

  static const duration = Duration(seconds: 6);

  final ShopProduct celebration;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds =
        progress.value *
        duration.inMilliseconds /
        Duration.millisecondsPerSecond;
    switch (celebration) {
      case ShopProduct.celebrationConfetti:
        _Confetti(canvas, size, seconds).paint();
      case ShopProduct.celebrationFireworks:
        _Fireworks(canvas, size, seconds).paint();
      case ShopProduct.celebrationSmash:
        _Shot(canvas, size, seconds).paint();
      case _:
        break;
    }
  }

  @override
  bool shouldRepaint(CelebrationPainter old) => old.celebration != celebration;
}

/// How far something gets with the speed 1 while the air slows it down.
double _slowed(double seconds, double drag) =>
    (1 - exp(-drag * seconds)) / drag;

/// Two cannons at the bottom shoot paper into the air, twice. It slows down,
/// turns over and flutters back to the ground.
class _Confetti {
  _Confetti(this.canvas, this.size, this.seconds);

  final Canvas canvas;
  final Size size;
  final double seconds;

  static const _shots = [0.1, 1.0];
  static const _pieces = 95;
  static const _drag = 2.6;

  void paint() {
    final Size(:width, :height) = size;
    final random = Random(11);
    final fall = height * 0.42;
    for (final shot in _shots) {
      for (final side in [1, -1]) {
        final t = seconds - shot;
        final mouth = Offset(side == 1 ? width * 0.03 : width * 0.97, height);
        if (t > 0 && t < 0.35) {
          final fade = 1 - t / 0.35;
          paintGlow(
            canvas,
            mouth,
            height * (0.35 + t),
            partyColors[4].withValues(alpha: 0.8 * fade),
          );
        }
        for (var i = 0; i < _pieces; i++) {
          // Taken before anything is skipped, so that every piece keeps its own.
          final rise = height * (0.35 + 0.95 * random.nextDouble());
          final reach = width * (0.02 + 0.62 * pow(random.nextDouble(), 1.2));
          final late = random.nextDouble() * 0.12;
          final spin = 5 + 9 * random.nextDouble();
          final phase = random.nextDouble() * 2 * pi;
          final sway = 4 + 7 * random.nextDouble();
          final length = 5.0 + 4 * random.nextDouble();
          final ground = height - 1.5 - 9 * pow(random.nextDouble(), 2);
          final weight = 0.8 + 0.5 * random.nextDouble();
          final color = partyColors[random.nextInt(partyColors.length)];
          final flight = t - late;
          if (flight <= 0) continue;

          Offset at(double time) {
            final slowed = _slowed(time, _drag) * _drag;
            final sink = fall * weight * (time - _slowed(time, _drag));
            final flutter = 1 - exp(-1.2 * time);
            return Offset(
              mouth.dx +
                  side * reach * slowed +
                  sin(time * 3.2 + phase) * sway * flutter,
              height - rise * slowed + sink,
            );
          }

          var position = at(flight);
          final isDown = flight > 0.5 && position.dy >= ground;
          if (isDown) position = Offset(position.dx, ground);
          final turn = isDown ? 0.75 : cos(flight * spin + phase);
          final paint = Paint()
            // The back of the paper is darker.
            ..color = turn < 0
                ? Color.lerp(color, const Color(0xFF000000), 0.25)!
                : color;
          if (i % 12 == 0 && !isDown) {
            _streamer(at, flight, phase, paint);
            continue;
          }
          canvas
            ..save()
            ..translate(position.dx, position.dy)
            ..rotate(isDown ? phase : phase + flight * spin * 0.35)
            ..scale(1, turn.abs().clamp(0.12, 1));
          i % 5 == 0
              ? canvas.drawCircle(Offset.zero, length * 0.42, paint)
              : canvas.drawRect(
                  Rect.fromCenter(
                    center: Offset.zero,
                    width: length,
                    height: length * 0.62,
                  ),
                  paint,
                );
          canvas.restore();
        }
      }
    }
  }

  void _streamer(
    Offset Function(double time) at,
    double flight,
    double phase,
    Paint paint,
  ) {
    final path = Path();
    for (var j = 0; j < 16; j++) {
      final time = max(0.0, flight - j * 0.035);
      final point =
          at(time) + Offset(sin(j * 1.1 + phase + flight * 5) * 3.5, j * 1.6);
      j == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }
}

enum _ShellKind { ball, willow, ring }

typedef _Shell = ({
  double launch,
  double x,
  double y,
  double reach,
  _ShellKind kind,
  Color outer,
  Color inner,
});

/// Rockets climb with a tail and burst into sparks, which slow down, sink and
/// twinkle before they go out.
class _Fireworks {
  _Fireworks(this.canvas, this.size, this.seconds);

  final Canvas canvas;
  final Size size;
  final double seconds;

  static const _climb = 0.65;
  static const _shells = <_Shell>[
    (
      launch: 0,
      x: 0.28,
      y: 0.34,
      reach: 0.44,
      kind: _ShellKind.ball,
      outer: _red,
      inner: _gold,
    ),
    (
      launch: 0.45,
      x: 0.74,
      y: 0.28,
      reach: 0.4,
      kind: _ShellKind.ball,
      outer: _blue,
      inner: _white,
    ),
    (
      launch: 0.95,
      x: 0.5,
      y: 0.24,
      reach: 0.5,
      kind: _ShellKind.willow,
      outer: _gold,
      inner: _gold,
    ),
    (
      launch: 1.5,
      x: 0.14,
      y: 0.3,
      reach: 0.34,
      kind: _ShellKind.ring,
      outer: _green,
      inner: _white,
    ),
    (
      launch: 1.7,
      x: 0.86,
      y: 0.36,
      reach: 0.38,
      kind: _ShellKind.ball,
      outer: _violet,
      inner: _pink,
    ),
    (
      launch: 2.35,
      x: 0.36,
      y: 0.26,
      reach: 0.44,
      kind: _ShellKind.ball,
      outer: _green,
      inner: _gold,
    ),
    (
      launch: 2.6,
      x: 0.66,
      y: 0.32,
      reach: 0.42,
      kind: _ShellKind.ring,
      outer: _pink,
      inner: _gold,
    ),
    // All at once in the end.
    (
      launch: 3.2,
      x: 0.2,
      y: 0.3,
      reach: 0.44,
      kind: _ShellKind.ball,
      outer: _blue,
      inner: _white,
    ),
    (
      launch: 3.25,
      x: 0.8,
      y: 0.3,
      reach: 0.44,
      kind: _ShellKind.ball,
      outer: _red,
      inner: _gold,
    ),
    (
      launch: 3.35,
      x: 0.5,
      y: 0.22,
      reach: 0.6,
      kind: _ShellKind.willow,
      outer: _gold,
      inner: _white,
    ),
  ];

  static const _red = Color(0xFFFF3B30);
  static const _gold = Color(0xFFFFC246);
  static const _blue = Color(0xFF3D8BFF);
  static const _green = Color(0xFF35E07A);
  static const _violet = Color(0xFFA95CFF);
  static const _pink = Color(0xFFFF6FB5);
  static const _white = Color(0xFFFFF4DC);

  void paint() {
    final Size(:width, :height) = size;
    for (final (index, shell) in _shells.indexed) {
      final time = seconds - shell.launch;
      if (time < 0) continue;
      final center = Offset(shell.x * width, shell.y * height);
      final random = Random(index + 1);
      time < _climb
          ? _rocket(center, time / _climb, random)
          : _burst(shell, center, time - _climb, random);
    }
    // Everybody watches it from below.
    paintCrowd(canvas, size, seconds: min(seconds, 5.5));
  }

  void _rocket(Offset target, double progress, Random random) {
    Offset at(double p) => Offset(
      target.dx + (1 - p) * size.width * 0.03,
      size.height + (target.dy - size.height) * (1 - pow(1 - p, 2)),
    );
    for (var i = 0; i < 14; i++) {
      final behind = progress - i * 0.028;
      if (behind < 0) break;
      canvas.drawCircle(
        at(behind) + Offset((random.nextDouble() - 0.5) * i * 0.5, i * 0.4),
        max(0.4, 1.7 - i * 0.1),
        Paint()..color = _gold.withValues(alpha: 0.9 * (1 - i / 14)),
      );
    }
    paintGlow(canvas, at(progress), 7, _white.withValues(alpha: 0.9));
  }

  void _burst(_Shell shell, Offset center, double time, Random random) {
    final isWillow = shell.kind == _ShellKind.willow;
    final life = isWillow ? 2.3 : 1.6;
    if (time > life) return;
    final reach = shell.reach * size.height;
    if (time < 0.3) {
      final fade = 1 - time / 0.3;
      paintGlow(
        canvas,
        center,
        reach * 0.9,
        _white.withValues(alpha: 0.7 * fade),
      );
    }
    paintGlow(
      canvas,
      center,
      reach * 1.5,
      shell.outer.withValues(alpha: 0.24 * (1 - time / life)),
    );

    final drag = isWillow ? 2.2 : 3.4;
    final gravity = size.height * (isWillow ? 0.42 : 0.3);
    final sparks = shell.kind == _ShellKind.ring ? 44 : 110;
    for (var i = 0; i < sparks; i++) {
      // Even on a ball, seen from the side.
      final z = 1 - 2 * (i + 0.5) / sparks;
      final angle = i * 2.39996 + random.nextDouble() * 0.25;
      final flat = sqrt(1 - z * z);
      final isInner = shell.kind == _ShellKind.ball && i % 3 == 0;
      final speed = (isInner ? 0.55 : 1) * (0.92 + 0.16 * random.nextDouble());
      final late = random.nextDouble();
      final direction = shell.kind == _ShellKind.ring
          ? Offset(cos(i * 2 * pi / sparks), sin(i * 2 * pi / sparks) * 0.45)
          : Offset(cos(angle) * flat, sin(angle) * flat);

      Offset at(double moment) {
        final slowed = _slowed(moment, drag);
        return center +
            direction * (reach * speed * slowed * drag) +
            Offset(0, gravity * (moment - slowed) / drag * 1.6);
      }

      final age = time / (life * (0.75 + 0.25 * late));
      if (age >= 1) continue;
      var light = pow(1 - age, 0.8).toDouble();
      if (age > 0.55) {
        light *= 0.35 + 0.65 * (0.5 + 0.5 * sin(seconds * 38 + i * 2.1));
      }
      final color = Color.lerp(
        _white,
        isInner ? shell.inner : shell.outer,
        (time / 0.22).clamp(0.0, 1.0),
      )!;
      final step = isWillow ? 0.085 : 0.06;
      var from = at(time);
      final head = from;
      for (var tail = 0; tail < (isWillow ? 5 : 3); tail++) {
        final moment = time - (tail + 1) * step;
        if (moment < 0) break;
        final to = at(moment);
        canvas.drawLine(
          from,
          to,
          Paint()
            ..blendMode = BlendMode.plus
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 1.9 - tail * 0.3
            ..color = color.withValues(alpha: light * (1 - tail * 0.19)),
        );
        from = to;
      }
      canvas.drawCircle(
        head,
        3.2,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = color.withValues(alpha: 0.22 * light),
      );
    }
  }
}

/// A burning ball flies at the screen and breaks its glass.
class _Shot {
  _Shot(this.canvas, this.size, this.seconds);

  final Canvas canvas;
  final Size size;
  final double seconds;

  static const _hit = 0.95;
  static const _white = Color(0xFFFFFFFF);
  static const _flames = [
    Color(0xFFFFF3B0),
    Color(0xFFFFC02E),
    Color(0xFFFF7A1A),
    Color(0xFFE5261B),
  ];

  Offset get _start => Offset(size.width * 0.16, size.height * 0.16);
  Offset get _target => Offset(size.width * 0.5, size.height * 0.5);
  double get _radius => size.height * 0.33;

  /// The place and the size of the ball on its way, as something that comes
  /// closer at an even speed.
  (Offset, double) _ball(double progress) {
    final scale = 1 / (1 + (1 - progress) * 13);
    final way = (scale - 1 / 14) / (1 - 1 / 14);
    final curve = sin(way * pi) * size.height * 0.12;
    return (
      Offset.lerp(_start, _target, way)! - Offset(0, curve),
      _radius * scale,
    );
  }

  void paint() {
    final after = seconds - _hit;
    if (after >= 0) _glass(after);
    if (after < 0) {
      final progress = (seconds / _hit).clamp(0.0, 1.0);
      if (progress > 0) _flight(progress);
      return;
    }
    // It sticks for a moment, then drops.
    final drop = max(0.0, after - 0.22);
    final position =
        _target +
        Offset(size.width * 0.05 * drop, size.height * 1.9 * drop * drop);
    if (position.dy < size.height + _radius) {
      _drawBall(
        position,
        _radius,
        1.2 + drop * 2.5,
        squash: 1 - 0.16 * exp(-after * 14),
      );
    }
    _shards(after);
    if (after < 0.3) {
      final fade = 1 - after / 0.3;
      paintGlow(
        canvas,
        _target,
        size.width * 0.7,
        _flames[0].withValues(alpha: 0.95 * fade),
      );
    }
  }

  void _flight(double progress) {
    final random = Random(5);
    final (center, radius) = _ball(progress);
    final away = _start - _target;
    final back = away / away.distance;
    paintGlow(canvas, center, radius * 2.6, _flames[2].withValues(alpha: 0.7));
    for (var i = 70; i > 0; i--) {
      final behind = i / 70;
      final place = center + back * (radius * 2.9 * behind);
      final jitter = Offset(
        random.nextDouble() - 0.5,
        random.nextDouble() - 0.5,
      );
      final flicker = 0.75 + 0.25 * sin(seconds * 40 + i * 1.7);
      canvas.drawCircle(
        place + jitter * radius * (0.5 + 1.1 * behind),
        radius * (1.08 - 0.85 * behind) * flicker,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = _flames[min(3, (behind * 4).floor())].withValues(
            alpha: 0.2 * (1.1 - behind),
          ),
      );
    }
    _drawBall(center, radius, progress * 7);
  }

  void _drawBall(
    Offset center,
    double radius,
    double turn, {
    double squash = 1,
  }) {
    final area = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(2 - squash, squash)
      ..clipPath(Path()..addOval(area))
      ..drawRect(area, Paint()..color = _white)
      ..save()
      ..rotate(turn);
    final black = Paint()..color = const Color(0xFF171B2E);
    final seam = Paint()
      ..color = const Color(0xFF171B2E)
      ..strokeWidth = radius * 0.05;
    Path pentagon(Offset middle, double reach, double start) {
      final path = Path();
      for (var i = 0; i < 5; i++) {
        final point =
            middle + Offset.fromDirection(start + i * 2 * pi / 5, reach);
        i == 0
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      return path..close();
    }

    canvas.drawPath(pentagon(Offset.zero, radius * 0.36, -pi / 2), black);
    for (var i = 0; i < 5; i++) {
      final angle = -pi / 2 + i * 2 * pi / 5;
      final corner = Offset.fromDirection(angle, radius * 0.36);
      final fork = Offset.fromDirection(angle, radius * 0.66);
      canvas
        ..drawLine(corner, fork, seam)
        ..drawPath(
          pentagon(
            Offset.fromDirection(angle + pi / 5, radius * 1.0),
            radius * 0.36,
            angle + pi / 5 + pi,
          ),
          black,
        );
      for (final side in [1, -1]) {
        canvas.drawLine(
          fork,
          Offset.fromDirection(angle + side * pi / 5 * 0.72, radius * 0.82),
          seam,
        );
      }
    }
    canvas
      ..restore()
      ..drawRect(
        area,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.5),
            radius: 1.15,
            colors: [Color(0x00000000), Color(0x22000000), Color(0x99000000)],
            stops: [0.3, 0.65, 1],
          ).createShader(area),
      )
      ..restore();
  }

  /// The cracks run out from the hit and stay, faintly behind the text.
  void _glass(double after) {
    final random = Random(21);
    final grown = Curves.easeOutCubic.transform((after / 0.16).clamp(0, 1));
    final calm = ((after - 1.2) / 2.5).clamp(0.0, 1.0);
    final alpha = 0.9 - 0.5 * calm;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final longest = size.width * 0.62;
    const rays = 17;
    final corners = <List<Offset>>[];
    for (var i = 0; i < rays; i++) {
      final angle = (i + random.nextDouble() * 0.7) * 2 * pi / rays;
      final reach = longest * (0.55 + 0.45 * random.nextDouble());
      final points = [
        for (var j = 0; j <= 6; j++)
          _target +
              Offset.fromDirection(
                angle + (random.nextDouble() - 0.5) * 0.16,
                size.height * 0.08 + reach * grown * j / 6,
              ),
      ];
      corners.add(points);
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas
        // The edge of the glass catches the light on one side.
        ..drawPath(
          path.shift(const Offset(1, 1.2)),
          line
            ..strokeWidth = 1.6
            ..color = const Color(0xFF000000).withValues(alpha: alpha * 0.5),
        )
        ..drawPath(
          path,
          line
            ..strokeWidth = i.isEven ? 1.5 : 0.9
            ..color = _white.withValues(alpha: alpha),
        );
    }
    for (final ring in [1, 2, 3]) {
      for (var i = 0; i < rays; i++) {
        final skip = random.nextDouble() < 0.12 * ring;
        final next = corners[(i + 1) % rays];
        if (skip) continue;
        final area = Path()
          ..moveTo(corners[i][ring - 1].dx, corners[i][ring - 1].dy)
          ..lineTo(next[ring - 1].dx, next[ring - 1].dy)
          ..lineTo(next[ring].dx, next[ring].dy)
          ..lineTo(corners[i][ring].dx, corners[i][ring].dy)
          ..close();
        canvas
          ..drawPath(
            area,
            Paint()
              ..color = _white.withValues(
                alpha: random.nextDouble() * 0.16 * alpha,
              ),
          )
          ..drawLine(
            corners[i][ring],
            next[ring],
            line
              ..strokeWidth = 0.9
              ..color = _white.withValues(alpha: alpha * 0.8),
          );
      }
    }
  }

  void _shards(double after) {
    final random = Random(33);
    final drag = 1.4;
    for (var i = 0; i < 46; i++) {
      final angle = random.nextDouble() * 2 * pi;
      final speed = size.height * (0.5 + 2.2 * random.nextDouble());
      final spin = (random.nextDouble() - 0.5) * 16;
      final edge = 3 + 9 * random.nextDouble();
      final isSpark = i % 3 == 0;
      final slowed = _slowed(after, drag);
      final position =
          _target +
          Offset.fromDirection(angle, speed * slowed) +
          Offset(0, size.height * 1.5 * after * after * 0.5);
      if (position.dy > size.height + 12) continue;
      if (isSpark) {
        paintGlow(
          canvas,
          position,
          edge * 0.9,
          _flames[i % 3].withValues(alpha: (1 - after / 1.4).clamp(0, 1)),
        );
        continue;
      }
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(angle + spin * after)
        ..scale(1, 0.3 + 0.7 * cos(spin * after * 1.3).abs())
        ..drawPath(
          Path()
            ..moveTo(-edge * 0.5, edge * 0.4)
            ..lineTo(edge * 0.7, edge * 0.2)
            ..lineTo(-edge * 0.1, -edge * 0.7)
            ..close(),
          Paint()..color = _white.withValues(alpha: 0.4 + 0.4 * (i % 4) / 4),
        )
        ..restore();
    }
  }
}
