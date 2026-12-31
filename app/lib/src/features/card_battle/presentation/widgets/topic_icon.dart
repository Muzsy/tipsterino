import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/card_battle.dart';

/// The sign of a topic: a ball, a rising line, or a podium.
class TopicIcon extends StatelessWidget {
  const TopicIcon(
    this.topic, {
    super.key,
    required this.size,
    required this.color,
  });

  final CardTopic topic;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _TopicPainter(topic, color),
  );
}

class _TopicPainter extends CustomPainter {
  const _TopicPainter(this.topic, this.color);

  final CardTopic topic;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final fill = Paint()..color = color;
    Paint line(double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (topic) {
      case CardTopic.goals:
        const center = Offset(12, 12);
        Offset at(double radius, int corner) =>
            center + Offset.fromDirection(corner * 2 * pi / 5 - pi / 2, radius);
        canvas
          ..drawCircle(center, 9.5, line(2.2))
          ..drawPath(
            Path()..addPolygon([for (var i = 0; i < 5; i++) at(4.7, i)], true),
            fill,
          );
        for (var i = 0; i < 5; i++) {
          canvas.drawLine(at(4.7, i), at(9.2, i), line(1.8));
        }
      case CardTopic.form:
        canvas
          ..drawPath(
            Path()
              ..moveTo(3, 17)
              ..lineTo(9, 11)
              ..lineTo(13, 15)
              ..lineTo(20, 7),
            line(3.2),
          )
          ..drawPath(
            Path()
              ..moveTo(14, 5.5)
              ..lineTo(21.5, 5.5)
              ..lineTo(21.5, 13)
              ..close(),
            fill,
          );
      case CardTopic.place:
        canvas
          ..drawRect(const Rect.fromLTRB(9, 7, 15, 21), fill)
          ..drawRect(const Rect.fromLTRB(2, 12, 8, 21), fill)
          ..drawRect(const Rect.fromLTRB(16, 14.5, 22, 21), fill)
          ..drawPath(
            Path()..addPolygon([
              for (var i = 0; i < 10; i++)
                const Offset(12, 3.2) +
                    Offset.fromDirection(
                      i * pi / 5 - pi / 2,
                      i.isEven ? 3 : 1.3,
                    ),
            ], true),
            fill,
          );
    }
  }

  @override
  bool shouldRepaint(_TopicPainter oldDelegate) =>
      topic != oldDelegate.topic || color != oldDelegate.color;
}
