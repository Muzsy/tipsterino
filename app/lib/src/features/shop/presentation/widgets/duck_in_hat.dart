import 'package:flutter/material.dart';

import 'package:tipsterino/src/features/hats/hats.dart';

import 'duck_icon.dart';

/// The duck of the shop with a hat on.
class DuckInHat extends StatelessWidget {
  const DuckInHat(this.hat, {super.key, this.size = 46});

  /// Null for none.
  final Hat? hat;

  /// The height of the duck, without the hat.
  final double size;

  @override
  Widget build(BuildContext context) {
    final duck = DuckIcon(size: size);
    final hat = this.hat;
    if (hat == null) return duck;
    final width = size * DuckIcon.aspectRatio;
    // The head is at the same place in every look.
    final head = width * 0.46;
    final center = Offset(width * 0.6, size * 0.31);
    const area = HatPicture.area;
    return Padding(
      padding: EdgeInsets.only(top: head * 0.45),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          duck,
          Positioned(
            left: center.dx - head / 2 + head * area.left / 100,
            top: center.dy - head / 2 + head * area.top / 100,
            child: IgnorePointer(
              child: HatPicture(hat, width: head * area.width / 100),
            ),
          ),
        ],
      ),
    );
  }
}
