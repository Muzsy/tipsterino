import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/scene_ink.dart';

/// Paper that falls once over a won game, much simpler than what the shop sells.
/// With animations switched off there is none.
class PaperRain extends StatefulWidget {
  const PaperRain({super.key});

  @override
  State<PaperRain> createState() => _PaperRainState();
}

class _PaperRainState extends State<PaperRain>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted || MediaQuery.disableAnimationsOf(context)) return;
    _hasStarted = true;
    _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(size: Size.infinite, painter: _RainPainter(_progress)),
  );
}

class _RainPainter extends CustomPainter {
  _RainPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _pieces = 26;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value == 0 || progress.value == 1) return;
    final random = Random(5);
    for (var i = 0; i < _pieces; i++) {
      final x = random.nextDouble() * size.width;
      final delay = random.nextDouble() * 0.5;
      final turns = 1 + random.nextDouble() * 2;
      final time = (progress.value - delay) / 0.5;
      if (time <= 0 || time >= 1) continue;
      canvas
        ..save()
        ..translate(x + sin(time * 6 + i) * 8, -12 + time * (size.height + 24))
        ..rotate(time * turns * 2 * pi)
        ..drawRect(
          const Rect.fromLTWH(-4, -6, 8, 12),
          Paint()..color = SceneInk.paper[i % SceneInk.paper.length],
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => false;
}
