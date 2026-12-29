import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_skin.dart';

/// How far something is: a ball on its way to the goal. The numbers have to be
/// beside it as text.
class PitchProgress extends StatelessWidget {
  const PitchProgress({super.key, required this.value});

  /// From 0 to 1, where the ball is in the goal.
  final double value;

  static const _height = 46.0;
  static const _ball = 32.0;
  static const _goal = 40.0;
  static const _edge = 8.0;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: skin.controlRadius,
        child: CustomPaint(
          painter: const _PitchPainter(goalSpace: _goal + _edge * 2),
          child: SizedBox(
            height: _height,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                // Until it is done the ball stays in front of the goal.
                final end = value >= 1
                    ? width - _edge - (_goal + _ball) / 2
                    : _edge + (width - _goal - _ball - _edge * 3) * value;
                return TweenAnimationBuilder(
                  tween: Tween(begin: _edge, end: end),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, left, ball) => Stack(
                    children: [
                      Positioned(
                        right: _edge,
                        bottom: 4,
                        child: SvgPicture.asset(
                          'assets/play/goal.svg',
                          width: _goal,
                        ),
                      ),
                      Positioned(
                        left: left,
                        top: (_height - _ball) / 2,
                        child: Transform.rotate(
                          // Upright where it stops.
                          angle: (left - end) / (_ball / 2) % (2 * pi),
                          child: ball,
                        ),
                      ),
                    ],
                  ),
                  child: SvgPicture.asset(
                    skin.look.ballAsset,
                    width: _ball,
                    height: _ball,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Mown grass with a dashed line up to the goal. Grass is green in every look.
class _PitchPainter extends CustomPainter {
  const _PitchPainter({required this.goalSpace});

  final double goalSpace;

  static const _light = Color(0xFF2F9A52);
  static const _dark = Color(0xFF2A8D4A);
  static const _line = Color(0xB0FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _light);
    for (var x = 28.0; x < size.width; x += 56) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, 28, size.height),
        Paint()..color = _dark,
      );
    }
    final line = Paint()
      ..color = _line
      ..strokeWidth = 3;
    for (var x = 12.0; x + 8 < size.width - goalSpace; x += 14) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(x + 8, size.height / 2),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_PitchPainter old) => old.goalSpace != goalSpace;
}
