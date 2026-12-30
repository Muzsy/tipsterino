import 'package:flutter/material.dart';

import '../../domain/gift.dart';

/// A small, still picture of a gift: the avatar in a circle, or the end of the scene.
///
/// An image, not the drawing: the browser draws the whole page again in every frame
/// of a scroll, and the drawings are too detailed for that.
class GiftThumbnail extends StatelessWidget {
  const GiftThumbnail(
    this.gift, {
    super.key,
    required this.width,
    this.opacity = 1,
  });

  final Gift gift;

  /// At most 72 for an avatar and 96 for a scene, the images are made for that.
  final double width;
  final double opacity;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/gifts/small/${gift.name}.webp',
    width: width,
    height: gift.kind == GiftKind.avatar ? width : width * 190 / 320,
    opacity: AlwaysStoppedAnimation(opacity),
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}
