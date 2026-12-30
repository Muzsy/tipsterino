import 'package:flutter/material.dart';

import '../../domain/hat.dart';

/// The drawing of a hat. It is made for a head that is a circle: [HatOn] puts it
/// there.
class HatPicture extends StatelessWidget {
  const HatPicture(this.hat, {super.key, required this.width});

  final Hat hat;
  final double width;

  /// Of the drawing, where the head is a circle at the origin with the diameter 100.
  static const area = Rect.fromLTWH(-24, -62, 148, 172);

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/shop/hats/${hat.name}${width > 60 ? '' : '_small'}.webp',
    width: width,
    height: width * area.height / area.width,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    gaplessPlayback: true,
  );
}

/// A hat on a round picture. It takes no place: it stands out over the picture.
class HatOn extends StatelessWidget {
  const HatOn({
    super.key,
    required this.hat,
    required this.diameter,
    this.isFramed = false,
    required this.child,
  });

  final Hat? hat;

  /// Of [child], with its frame.
  final double diameter;

  /// Whether a part of the [diameter] is a frame around the picture.
  final bool isFramed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hat = this.hat;
    if (hat == null) return child;
    // It covers the top of the frame, so it is a bit bigger than the picture.
    final head = diameter * (isFramed ? 0.87 : 1);
    final inset = (diameter - head) / 2;
    const area = HatPicture.area;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          left: inset + head * area.left / 100,
          top: inset + head * area.top / 100,
          child: IgnorePointer(
            child: HatPicture(hat, width: head * area.width / 100),
          ),
        ),
      ],
    );
  }
}

/// A hat by itself, without the empty places around it. For a hat that is not
/// wider than the head.
class HatAlone extends StatelessWidget {
  const HatAlone(this.hat, {super.key, required this.width});

  final Hat hat;
  final double width;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Align(
      alignment: const Alignment(0, -0.9),
      widthFactor: 100 / HatPicture.area.width,
      heightFactor: 90 / HatPicture.area.height,
      child: HatPicture(hat, width: width),
    ),
  );
}
