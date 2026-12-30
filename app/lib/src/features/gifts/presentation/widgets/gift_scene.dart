import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/widgets/scene_player.dart';

import '../../domain/gift.dart';

/// A moving part of a scene: its drawing, and where it is after some seconds, away
/// from its place in the drawing.
typedef _Actor = ({String asset, Offset Function(double seconds) at});

/// The celebration of a gift: a short scene on the pitch. It plays once and ends as
/// it is drawn; a tap plays it again. With animations switched off, or without
/// [isPlaying], only its end is shown.
class GiftScene extends StatelessWidget {
  const GiftScene(this.gift, {super.key, this.isPlaying = true, this.radius});

  final Gift gift;
  final bool isPlaying;

  /// Of the corners. Null: the same as the cards.
  final double? radius;

  static const _duration = Duration(seconds: 5);

  List<_Actor> get _actors => switch (gift) {
    // The scorer comes from the left on the knees.
    Gift.slide => [
      (
        asset: 'slide_player',
        at: (seconds) => Offset(
          -260 * (1 - Curves.easeOutCubic.transform(min(1, seconds / 2.4))),
          0,
        ),
      ),
    ],
    // The ducks hop to the ball, the last one hurries.
    Gift.ducks => [
      for (final (i, late) in const [(1, 1.2), (2, 0.6), (3, 0.0)])
        (
          asset: 'ducks_$i',
          at: (seconds) {
            final way = min(1, max(0, seconds - late) / 3.4);
            return Offset(
              -260 * (1 - way.toDouble()),
              way < 1 ? -7 * sin(seconds * 2 * pi * 1.1 + i).abs() : 0,
            );
          },
        ),
    ],
    // The ball bounces on the nose, lower and lower.
    Gift.seal => [
      (
        asset: 'seal_ball',
        at: (seconds) => Offset(
          0,
          -38 *
              pow(1 - seconds / _duration.inSeconds, 1.4) *
              sin(seconds * pi / 0.9).abs(),
        ),
      ),
    ],
    _ => const [],
  };

  Widget _drawing(String name) => SvgPicture.asset(
    'assets/gifts/$name.svg',
    width: ScenePlayer.size.width,
    height: ScenePlayer.size.height,
    excludeFromSemantics: true,
  );

  @override
  Widget build(BuildContext context) => ScenePlayer(
    scene: gift,
    duration: _duration,
    isPlaying: isPlaying,
    radius: radius,
    builder: (_, progress) => Stack(
      children: [
        _drawing('${gift.name}_back'),
        for (final actor in _actors)
          AnimatedBuilder(
            animation: progress,
            builder: (_, child) => Transform.translate(
              offset: actor.at(progress.value * _duration.inSeconds),
              child: child,
            ),
            child: _drawing(actor.asset),
          ),
      ],
    ),
  );
}
