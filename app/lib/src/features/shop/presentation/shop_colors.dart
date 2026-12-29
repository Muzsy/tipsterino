import 'package:flutter/material.dart';

import '../domain/shop.dart';

/// Colours of a challenge card. The same in every look, so what is bought is what
/// both players see. Text must keep a contrast of 4.5:1 on every colour of [back].
@immutable
class CardColors {
  const CardColors({
    required this.back,
    required this.onBack,
    required this.figure,
    required this.detail,
  });

  static CardColors? of(ShopProduct? card) => _cards[card];

  final List<Color> back;
  final Color onBack;

  /// The score and the brightest parts of the drawing.
  final Color figure;

  /// The larger parts of the drawing.
  final Color detail;
}

const _cards = {
  ShopProduct.cardNight: CardColors(
    back: [Color(0xFF0A1238), Color(0xFF1B2F78)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFF12592F),
  ),
  ShopProduct.cardDerby: CardColors(
    back: [Color(0xFFB3152A), Color(0xFF173E9C)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE14D),
    detail: Color(0xFF000000),
  ),
  ShopProduct.cardFinal: CardColors(
    back: [Color(0xFF4A0D2B), Color(0xFF24071A)],
    onBack: Color(0xFFFFF6DC),
    figure: Color(0xFFFFD35A),
    detail: Color(0xFFD9A32B),
  ),
};

/// The two halves of the shield and its picture.
typedef CrestColors = ({Color light, Color dark, Color figure});

/// Null for the plain crest, which has the colours of the look.
CrestColors? crestColors(ShopProduct? crest) => _crests[crest];

const _crests = <ShopProduct, CrestColors>{
  ShopProduct.crestFire: (
    light: Color(0xFFE5392B),
    dark: Color(0xFFB21E1E),
    figure: Color(0xFFFFD84A),
  ),
  ShopProduct.crestBolt: (
    light: Color(0xFF3A3F9E),
    dark: Color(0xFF262A70),
    figure: Color(0xFFFFE34D),
  ),
  ShopProduct.crestPaw: (
    light: Color(0xFFF08A24),
    dark: Color(0xFFCC6A10),
    figure: Color(0xFF2B1605),
  ),
  ShopProduct.crestRocket: (
    light: Color(0xFF7B35B8),
    dark: Color(0xFF592188),
    figure: Color(0xFFFFFFFF),
  ),
  ShopProduct.crestAnchor: (
    light: Color(0xFF14808C),
    dark: Color(0xFF0B5C66),
    figure: Color(0xFFFFFFFF),
  ),
};

/// Of confetti, fireworks and scarves: seen on light and dark boxes alike.
const partyColors = [
  Color(0xFFE5392B),
  Color(0xFF2F7DF0),
  Color(0xFF22A45D),
  Color(0xFFF2589B),
  Color(0xFFFF9E1B),
  Color(0xFFFFFFFF),
];
