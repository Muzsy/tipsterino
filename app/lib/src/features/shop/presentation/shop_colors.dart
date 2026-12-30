import 'package:flutter/material.dart';

import '../domain/shop.dart';

/// Colours of a challenge card, and of the stage of a celebration when there is no
/// card. A celebration that is a scene has none. The same in every look, so what is bought is what
/// both players see. Text must keep a contrast of 4.5:1 on every colour of [back].
@immutable
class CardColors {
  const CardColors({
    required this.back,
    required this.onBack,
    required this.figure,
    required this.detail,
    this.picture,
  });

  static CardColors? of(ShopProduct? product) => _cards[product];

  final List<Color> back;
  final Color onBack;

  /// The score and the brightest parts of the drawing.
  final Color figure;

  /// The larger parts of the drawing.
  final Color detail;

  /// The name of the picture that is the background. The text has a glow of [back]
  /// then.
  final String? picture;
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
  ShopProduct.cardCrowd: CardColors(
    back: [Color(0xFF04262C), Color(0xFF0C5552)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFD27A),
    detail: Color(0xFFFF6A2B),
  ),
  ShopProduct.cardSnow: CardColors(
    back: [Color(0xFF0B1B4A)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFFFFFFFF),
    picture: 'snow',
  ),
  ShopProduct.cardCarnival: CardColors(
    back: [Color(0xFF2A0B45)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFFFFD02E),
    picture: 'carnival',
  ),
  ShopProduct.cardPodium: CardColors(
    back: [Color(0xFF0E1740)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFFFFD02E),
    picture: 'podium',
  ),
  ShopProduct.cardSpooky: CardColors(
    back: [Color(0xFF1B0B35)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFFFF8F26),
    picture: 'spooky',
  ),
  ShopProduct.cardRain: CardColors(
    back: [Color(0xFF13263A)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFFA9D6E6),
    picture: 'rain',
  ),
  ShopProduct.cardStreet: CardColors(
    back: [Color(0xFF3A150C)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE66B),
    detail: Color(0xFFFFCE7A),
    picture: 'street',
  ),
  ShopProduct.celebrationConfetti: CardColors(
    back: [Color(0xFF2A1068), Color(0xFF5A1E9C)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE14D),
    detail: Color(0xFFFFFFFF),
  ),
  ShopProduct.celebrationFireworks: CardColors(
    back: [Color(0xFF060A24), Color(0xFF1C1F5C)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE14D),
    detail: Color(0xFFFFFFFF),
  ),
  ShopProduct.celebrationSmash: CardColors(
    back: [Color(0xFF0B1B2E), Color(0xFF14405A)],
    onBack: Color(0xFFFFFFFF),
    figure: Color(0xFFFFE14D),
    detail: Color(0xFFFFFFFF),
  ),
};

/// The two halves of the shield and its picture. There is no `figure` for an
/// animal, which is a drawing with its own colours.
typedef CrestColors = ({Color light, Color dark, Color? figure});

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
  ShopProduct.crestLion: (
    light: Color(0xFF2458B8),
    dark: Color(0xFF173C85),
    figure: null,
  ),
  ShopProduct.crestWolf: (
    light: Color(0xFF7A2E8E),
    dark: Color(0xFF56196A),
    figure: null,
  ),
  ShopProduct.crestBear: (
    light: Color(0xFF2E9A5B),
    dark: Color(0xFF1D6E3F),
    figure: null,
  ),
  ShopProduct.crestEagle: (
    light: Color(0xFFD8323E),
    dark: Color(0xFFA31C2A),
    figure: null,
  ),
  ShopProduct.crestShark: (
    light: Color(0xFF12A5C9),
    dark: Color(0xFF0A7793),
    figure: null,
  ),
  ShopProduct.crestFox: (
    light: Color(0xFF1F6B52),
    dark: Color(0xFF124636),
    figure: null,
  ),
  ShopProduct.crestTiger: (
    light: Color(0xFF30344A),
    dark: Color(0xFF1C1F30),
    figure: null,
  ),
  ShopProduct.crestBoar: (
    light: Color(0xFFF0B429),
    dark: Color(0xFFC98B0E),
    figure: null,
  ),
  ShopProduct.crestDragon: (
    light: Color(0xFF9E1B3C),
    dark: Color(0xFF6E0E28),
    figure: null,
  ),
  ShopProduct.crestOctopus: (
    light: Color(0xFF1B3E86),
    dark: Color(0xFF102A60),
    figure: null,
  ),
};

/// Of confetti.
const partyColors = [
  Color(0xFFE5392B),
  Color(0xFF2F7DF0),
  Color(0xFF22A45D),
  Color(0xFFF2589B),
  Color(0xFFFF9E1B),
  Color(0xFFFFFFFF),
];
