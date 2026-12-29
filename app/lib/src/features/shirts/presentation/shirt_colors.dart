import 'dart:ui';

import '../domain/shirt.dart';

/// The colours of the shirts are the same in every look: a player keeps them.
extension ShirtColorValue on ShirtColor {
  Color get value => switch (this) {
    ShirtColor.red => const Color(0xFFD0202E),
    ShirtColor.burgundy => const Color(0xFF7D1A33),
    ShirtColor.orange => const Color(0xFFF27A1A),
    ShirtColor.yellow => const Color(0xFFFFD21F),
    ShirtColor.green => const Color(0xFF16803F),
    ShirtColor.teal => const Color(0xFF12A594),
    ShirtColor.sky => const Color(0xFF6CB7E8),
    ShirtColor.blue => const Color(0xFF1F55C4),
    ShirtColor.purple => const Color(0xFF6A35A8),
    ShirtColor.pink => const Color(0xFFF28AB2),
    ShirtColor.white => const Color(0xFFFFFFFF),
    ShirtColor.black => const Color(0xFF20232E),
  };
}

/// Of the ready shirts, from the back to the front.
List<Color> readyShirtColors(ShirtPattern pattern) => switch (pattern) {
  ShirtPattern.tiger => const [
    Color(0xFFFFB52E),
    Color(0xFFEF5F14),
    Color(0xFF1B1620),
  ],
  ShirtPattern.retro => const [
    Color(0xFFFFF2D8),
    Color(0xFFF7E0B4),
    Color(0xFF8C2F39),
    Color(0xFFE0562B),
    Color(0xFFF5A623),
    Color(0xFF2A8C82),
  ],
  ShirtPattern.flames => const [
    Color(0xFF17141F),
    Color(0xFF45101C),
    Color(0xFFD3201F),
    Color(0xFFFF7A14),
    Color(0xFFFFD534),
  ],
  ShirtPattern.galaxy => const [
    Color(0xFF120B3C),
    Color(0xFF4A1D8F),
    Color(0xFFB02E8E),
    Color(0xFF36C5F0),
    Color(0xFFFFB84D),
    Color(0xFFFFFFFF),
  ],
  ShirtPattern.ice => const [Color(0xFFF2FCFF), Color(0xFF0F63B8)],
  ShirtPattern.nineties => const [
    Color(0xFF4A24A8),
    Color(0xFF12C2B0),
    Color(0xFFFF3D8B),
    Color(0xFFFFE02E),
    Color(0xFF1B1238),
  ],
  _ => const [],
};

const shirtOutline = Color(0xFF14204A);
const _light = Color(0xFFFFFFFF);

/// What the number and the name are written with: [ink], and [halo] around it.
({Color ink, Color halo}) shirtInk(Shirt shirt) {
  final backs = [
    shirt.main.value,
    if (shirt.pattern != ShirtPattern.plain) shirt.second.value,
  ];
  double worst(Color ink) =>
      backs.map((back) => contrast(ink, back)).reduce((a, b) => a < b ? a : b);
  return worst(_light) >= worst(shirtOutline)
      ? (ink: _light, halo: shirtOutline)
      : (ink: shirtOutline, halo: _light);
}

/// The better readable one of the two inks.
Color inkOn(Color back) =>
    contrast(_light, back) >= contrast(shirtOutline, back)
    ? _light
    : shirtOutline;

/// Contrast ratio of two colours, from 1 to 21.
double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}
