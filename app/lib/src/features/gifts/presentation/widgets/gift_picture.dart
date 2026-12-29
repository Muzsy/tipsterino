import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/gift.dart';
import 'gift_scene.dart';

/// What the user gets: the avatar in a circle, or the scene.
class GiftPicture extends StatelessWidget {
  const GiftPicture(
    this.gift, {
    super.key,
    required this.width,
    this.isPlaying = false,
  });

  final Gift gift;
  final double width;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) => switch (gift.kind) {
    GiftKind.avatar => ClipOval(
      child: SvgPicture.asset(
        'assets/gifts/${gift.name}.svg',
        width: width,
        height: width,
        excludeFromSemantics: true,
      ),
    ),
    GiftKind.celebration => SizedBox(
      width: width,
      child: GiftScene(gift, isPlaying: isPlaying, radius: width / 16),
    ),
  };
}
