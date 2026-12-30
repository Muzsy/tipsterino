import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

/// Ducks fly against the glass of the screen, flatten, slide down and lose some
/// feathers: the points that were just spent. Ends when they are gone or at a
/// tap. With animations switched off, or without the drawings, there is nothing.
Future<void> showDuckSplash(BuildContext context) async {
  if (MediaQuery.disableAnimationsOf(context)) return;
  final style = AppSkin.of(context).style;
  final look = AppSkin.of(context).look;
  final navigator = Navigator.of(context, rootNavigator: true);
  final PictureInfo flying;
  final PictureInfo flat;
  try {
    [flying, flat] = await Future.wait([
      for (final drawing in ['duck_front', 'duck_flat'])
        vg.loadPicture(SvgAssetLoader(look.playAsset(drawing)), null),
    ]);
  } catch (error) {
    debugPrint('The ducks could not be loaded: $error');
    return;
  }
  if (navigator.mounted) {
    await navigator.push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => DuckSplash(
          flying: flying,
          flat: flat,
          feather: style.duck,
          line: style.duckLine,
        ),
      ),
    );
  }
  flying.picture.dispose();
  flat.picture.dispose();
}

class DuckSplash extends StatefulWidget {
  const DuckSplash({
    super.key,
    required this.flying,
    required this.flat,
    required this.feather,
    required this.line,
  });

  final PictureInfo flying;
  final PictureInfo flat;
  final Color feather;
  final Color line;

  @override
  State<DuckSplash> createState() => _DuckSplashState();
}

class _DuckSplashState extends State<DuckSplash>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: _DuckSplashPainter.duration,
  );

  @override
  void initState() {
    super.initState();
    _progress
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _close();
      })
      ..forward();
  }

  void _close() {
    // Not a second time, and not what may be above it.
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: CustomPaint(
        size: Size.infinite,
        painter: _DuckSplashPainter(
          progress: _progress,
          flying: widget.flying,
          flat: widget.flat,
          feather: widget.feather,
          line: widget.line,
        ),
      ),
    ),
  );
}

/// Worked out from the time alone, so a moment always looks the same.
class _DuckSplashPainter extends CustomPainter {
  _DuckSplashPainter({
    required this.progress,
    required this.flying,
    required this.flat,
    required this.feather,
    required this.line,
  }) : super(repaint: progress);

  static const duration = Duration(milliseconds: 2750);

  /// Seconds from the start of a flight to the glass.
  static const _flight = 0.27;

  final Animation<double> progress;
  final PictureInfo flying;
  final PictureInfo flat;
  final Color feather;
  final Color line;

  static final _ducks = [
    _Duck(seed: 11, at: 0.3, place: const Offset(0.27, 0.24), radius: 54),
    _Duck(seed: 29, at: 0.55, place: const Offset(0.76, 0.3), radius: 50),
    _Duck(seed: 53, at: 0.95, place: const Offset(0.5, 0.48), radius: 104),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final total = duration.inMilliseconds / Duration.millisecondsPerSecond;
    final time = progress.value * total;
    // Made for a phone; larger on a larger screen.
    final scale = min(size.width / 372, size.height / 672).clamp(0.6, 1.8);
    final fade = ((total - time) / 0.3).clamp(0.0, 1.0);
    if (fade < 1) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, fade),
      );
    } else {
      canvas.save();
    }
    canvas.scale(scale);
    final area = size / scale;

    // The big one shakes the screen.
    final shaking = time - _ducks.last.at;
    if (shaking > 0 && shaking < 0.25) {
      final strength = (1 - shaking / 0.25) * 8;
      canvas.translate(sin(time * 90) * strength, cos(time * 70) * strength);
    }
    for (final duck in _ducks) {
      if (time >= duck.at) _paintFlat(canvas, area, duck, time - duck.at);
    }
    for (final duck in _ducks) {
      final flight = (time - duck.at + _flight) / _flight;
      if (flight >= 0 && flight < 1) _paintFlying(canvas, area, duck, flight);
    }
    for (final duck in _ducks) {
      if (time >= duck.at) {
        _paintFeathers(canvas, area, duck, time - duck.at);
      }
    }
    canvas.restore();
  }

  void _paintFlying(Canvas canvas, Size area, _Duck duck, double flight) {
    final target = duck.position(area);
    final start = Offset(target.dx + duck.side, area.height + 150);
    final rise = 1 - (1 - flight) * (1 - flight);
    canvas
      ..save()
      ..translate(
        ui.lerpDouble(start.dx, target.dx, flight)!,
        ui.lerpDouble(start.dy, target.dy, rise)!,
      )
      ..rotate(duck.turn * (1 - flight) + duck.tilt * flight);
    final side = duck.radius * (5 - 2.8 * flight) * 1.18;
    _draw(canvas, flying, Size.square(side));
    canvas.restore();
  }

  void _paintFlat(Canvas canvas, Size area, _Duck duck, double seconds) {
    final place = duck.position(area);
    final radius = duck.radius;
    final sliding = max(0.0, seconds - duck.hold);
    final way = sliding < 0.35
        ? sliding * 70
        : 24.5 + (sliding - 0.35) * 90 + pow(sliding - 0.35, 2) * 700;
    if (way > 1) {
      // What it leaves on the glass.
      final top = place.dy - radius * 0.4;
      for (final (offset, width) in [(-0.62, 0.3), (-0.1, 0.5), (0.6, 0.24)]) {
        final streak = Rect.fromLTWH(
          place.dx + radius * (offset - width / 2),
          top,
          radius * width,
          way + radius * 0.3,
        );
        canvas.drawRect(
          streak,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00EBF5FF), Color(0x99EBF5FF)],
            ).createShader(streak),
        );
      }
    }
    final wobble = exp(-seconds * 7) * cos(seconds * 30);
    final shape = Size(
      radius * 2.6 * (1.2 + 0.3 * wobble - min(0.14, sliding * 0.2)),
      radius * 2.6 * (0.86 - 0.26 * wobble + min(0.22, sliding * 0.3)),
    );
    canvas
      ..save()
      ..translate(
        place.dx + sin(sliding * 26) * min(3, sliding * 12),
        place.dy + way,
      )
      ..rotate(duck.tilt * (1 + sliding * 0.5));
    _draw(canvas, flat, shape);
    canvas.restore();
  }

  void _draw(Canvas canvas, PictureInfo info, Size size) {
    canvas
      ..save()
      ..translate(-size.width / 2, -size.height / 2)
      ..scale(size.width / info.size.width, size.height / info.size.height)
      ..drawPicture(info.picture)
      ..restore();
  }

  void _paintFeathers(Canvas canvas, Size area, _Duck duck, double seconds) {
    final place = duck.position(area);
    final spread = 1 - exp(-seconds * 3.2);
    final edge = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final one in duck.feathers) {
      final reach = one.speed * spread + duck.radius * 0.8;
      final swing = seconds * one.pace + one.phase;
      final size = one.size;
      canvas
        ..save()
        ..translate(
          place.dx + cos(one.angle) * reach + sin(swing) * 16 * spread,
          place.dy + sin(one.angle) * reach + seconds * seconds * 75,
        )
        ..rotate(sin(swing) * 0.9 + one.phase);
      final shape = Path()
        ..moveTo(0, size)
        ..cubicTo(
          -size * 0.62,
          size * 0.45,
          -size * 0.5,
          -size * 0.75,
          size * 0.12,
          -size,
        )
        ..cubicTo(size * 0.62, -size * 0.5, size * 0.5, size * 0.5, 0, size);
      final quill = Path()
        ..moveTo(0, size * 1.35)
        ..quadraticBezierTo(-size * 0.05, 0, size * 0.08, -size * 0.6);
      canvas
        ..drawPath(
          shape,
          Paint()..color = one.isWhite ? const Color(0xFFFFFFFF) : feather,
        )
        ..drawPath(shape, edge)
        ..drawPath(quill, edge)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_DuckSplashPainter old) => false;
}

typedef _Feather = ({
  double angle,
  double speed,
  double size,
  double phase,
  double pace,
  bool isWhite,
});

class _Duck {
  _Duck({
    required int seed,
    required this.at,
    required this.place,
    required this.radius,
  }) {
    final random = Random(seed);
    double next(double from, double to) =>
        from + (to - from) * random.nextDouble();
    side = next(-140, 140);
    turn = (random.nextBool() ? 1 : -1) * next(2, 5);
    tilt = next(-0.25, 0.25);
    hold = next(0.38, 0.58);
    feathers = [
      for (var i = 0; i < (radius > 70 ? 12 : 6); i++)
        (
          // Upwards and to the sides.
          angle: next(-pi, 0),
          speed: next(90, 280),
          size: radius * next(0.2, 0.33),
          phase: next(0, 6),
          pace: next(3, 5),
          isWhite: random.nextDouble() > 0.35,
        ),
    ];
  }

  /// Seconds until it hits the glass.
  final double at;

  /// Where, as a part of the screen.
  final Offset place;
  final double radius;

  /// How far to the side it starts.
  late final double side;
  late final double turn;
  late final double tilt;

  /// Seconds it sticks before it slides.
  late final double hold;
  late final List<_Feather> feathers;

  Offset position(Size area) =>
      Offset(area.width * place.dx, area.height * place.dy);
}
