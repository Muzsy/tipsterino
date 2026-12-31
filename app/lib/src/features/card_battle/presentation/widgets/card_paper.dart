import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';

/// How a look prints its cards. The same in both modes, as every drawing.
@immutable
class CardPaper {
  const CardPaper({
    required this.ground,
    required this.ink,
    required this.edge,
    required this.edgeWidth,
    required this.radius,
    required this.shadows,
    required this.pictureShade,
    this.pictureStrength = 0.72,
    this.hasPalePicture = false,
    this.darkClubGround,
    this.nameGround,
    this.crest = 64,
    this.win = const Color(0xFF17803F),
    this.loss = const Color(0xFFD2301B),
  });

  final Color ground;
  final Color ink;

  /// Of a large card, which is 150 wide.
  final Color edge;
  final double edgeWidth;
  final double radius;
  final List<BoxShadow> shadows;

  /// What the colour of the club is mixed with behind its picture.
  final Color pictureShade;
  final double pictureStrength;

  /// Whether the picture has a light ground on a large card too, because it has no
  /// outline that would set it off from the colour of the club.
  final bool hasPalePicture;

  /// Behind a club in black or navy, where the usual ground is too dark for it.
  final Color? darkClubGround;
  final Color? nameGround;

  /// The height of the picture of the club.
  final double crest;
  final Color win;
  final Color loss;

  static const draw = Color(0xFF8A8FA6);
  static const _shade = Color(0xFF0B1330);
  static const _wood = Color(0xFF6B3A14);

  static CardPaper of(AppLook look) => switch (look) {
    AppLook.stickers => const CardPaper(
      ground: SceneInk.white,
      ink: SceneInk.step,
      edge: SceneInk.white,
      edgeWidth: 5,
      radius: 13,
      shadows: [
        BoxShadow(color: Color(0x33000000), offset: Offset(0, 6)),
        BoxShadow(color: SceneInk.step, spreadRadius: 2),
      ],
      pictureShade: _shade,
    ),
    AppLook.stands => const CardPaper(
      ground: Color(0xFFFFF3CF),
      ink: Color(0xFF0E2A33),
      edge: Color(0xFFFFF3CF),
      edgeWidth: 5,
      radius: 5,
      shadows: [BoxShadow(color: Color(0x44000000), offset: Offset(0, 5))],
      pictureShade: _shade,
      hasPalePicture: true,
      crest: 44,
    ),
    AppLook.buttons => const CardPaper(
      ground: Color(0xFFF6EAD0),
      ink: Color(0xFF3B1D09),
      edge: Color(0xFF9A5A28),
      edgeWidth: 6,
      radius: 9,
      shadows: [
        BoxShadow(
          color: Color(0x66000000),
          offset: Offset(0, 6),
          blurRadius: 6,
        ),
        BoxShadow(color: _wood, spreadRadius: 1.5),
      ],
      pictureShade: Color(0xFF135A30),
      pictureStrength: 0.3,
      darkClubGround: Color(0xFF6DAE6B),
    ),
    AppLook.comic => const CardPaper(
      ground: SceneInk.white,
      ink: SceneInk.speech,
      edge: SceneInk.speech,
      edgeWidth: 4,
      radius: 5,
      shadows: [BoxShadow(color: SceneInk.speech, offset: Offset(5, 6))],
      pictureShade: SceneInk.white,
      pictureStrength: 0.8,
      nameGround: SceneInk.chosen,
    ),
    AppLook.arcade => const CardPaper(
      ground: Color(0xFF120C2C),
      ink: Color(0xFFE9E4FF),
      edge: Color(0xFF6FE3F5),
      edgeWidth: 3,
      radius: 0,
      shadows: [
        BoxShadow(color: Color(0x886FE3F5), blurRadius: 16),
        BoxShadow(color: Color(0xFF120C2C), spreadRadius: 3),
      ],
      pictureShade: Color(0xFF120C2C),
      pictureStrength: 0.45,
      darkClubGround: Color(0xFFA79DDC),
      win: Color(0xFF5CF2A0),
      loss: Color(0xFFFF5C7A),
    ),
    AppLook.calm => const CardPaper(
      ground: Color(0xFFFBF6EA),
      ink: Color(0xFF2A1420),
      edge: Color(0xFFE3C27E),
      edgeWidth: 1.5,
      radius: 13,
      shadows: [
        BoxShadow(
          color: Color(0x66000000),
          offset: Offset(0, 4),
          blurRadius: 12,
        ),
      ],
      pictureShade: _shade,
      hasPalePicture: true,
      crest: 54,
    ),
  };
}
