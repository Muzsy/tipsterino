import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/gift.dart';

/// A moving part of a scene: its drawing, and where it is after some seconds, away
/// from its place in the drawing.
typedef _Actor = ({String asset, Offset Function(double seconds) at});

/// The celebration of a gift: a short scene on the pitch. It plays once and ends as
/// it is drawn; a tap plays it again. With animations switched off, or without
/// [isPlaying], only its end is shown.
class GiftScene extends StatefulWidget {
  const GiftScene(this.gift, {super.key, this.isPlaying = true, this.radius});

  final Gift gift;
  final bool isPlaying;

  /// Of the corners. Null: the same as the cards.
  final double? radius;

  /// Of the drawings.
  static const _size = Size(320, 190);

  static const _duration = Duration(seconds: 5);

  @override
  State<GiftScene> createState() => _GiftSceneState();
}

class _GiftSceneState extends State<GiftScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: GiftScene._duration,
    value: 1,
  );
  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    _play();
  }

  void _play() {
    if (!widget.isPlaying || MediaQuery.disableAnimationsOf(context)) return;
    _progress.forward(from: 0);
  }

  @override
  void didUpdateWidget(GiftScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gift != widget.gift) _play();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  List<_Actor> get _actors => switch (widget.gift) {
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
              pow(1 - seconds / GiftScene._duration.inSeconds, 1.4) *
              sin(seconds * pi / 0.9).abs(),
        ),
      ),
    ],
    _ => const [],
  };

  Widget _drawing(String name) => SvgPicture.asset(
    'assets/gifts/$name.svg',
    width: GiftScene._size.width,
    height: GiftScene._size.height,
    excludeFromSemantics: true,
  );

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius;
    final scene = ClipRRect(
      borderRadius: radius == null
          ? AppSkin.of(context).cardRadius
          : BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: GiftScene._size.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: GiftScene._size,
            child: Stack(
              children: [
                _drawing('${widget.gift.name}_back'),
                for (final actor in _actors)
                  AnimatedBuilder(
                    animation: _progress,
                    builder: (_, child) => Transform.translate(
                      offset: actor.at(
                        _progress.value * GiftScene._duration.inSeconds,
                      ),
                      child: child,
                    ),
                    child: _drawing(actor.asset),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!widget.isPlaying) return scene;
    return GestureDetector(
      excludeFromSemantics: true,
      onTap: _play,
      child: scene,
    );
  }
}
