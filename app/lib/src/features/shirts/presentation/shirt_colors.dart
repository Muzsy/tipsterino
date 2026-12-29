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
