import 'dart:math';
import 'dart:ui';

import '../domain/shirt.dart';
import 'shirt_colors.dart';

/// Size of the drawing below.
const shirtDrawingSize = Size(200, 214);

const _outline =
    'M68 20 34 34Q24 39 20 50L6 88 39 102 48 84V196Q100 210 152 196V84'
    'L161 102 194 88 180 50Q176 39 166 34L132 20Q100 40 68 20Z';

/// The back of a designed shirt as SVG, without the name and the number. [isDetailed] adds
/// the folds and the seam, which would only be noise on a small picture.
String shirtSvg(Shirt shirt, {required bool isDetailed}) {
  final main = _hex(shirt.main.value);
  final sleeves = _hex(shirt.sleeves.value);
  final line = _hex(shirtOutline);
  final details = isDetailed
      ? '<g fill="none" stroke="#000" stroke-linecap="round" stroke-opacity=".16" stroke-width="3">'
            '<path d="M50 88Q60 104 56 128M150 88Q140 104 144 128M56 172Q74 184 96 182'
            'M146 168Q130 182 112 184M30 58Q36 70 34 84M170 58Q164 70 166 84"/></g>'
            '<path d="M48 189Q100 203 152 189" fill="none" stroke="#fff" stroke-opacity=".45" '
            'stroke-width="2" stroke-dasharray="5 4"/>'
      : '';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 214"><defs>'
      '<clipPath id="c"><path d="$_outline"/></clipPath>'
      '<linearGradient id="g"><stop offset="0" stop-color="#000" stop-opacity=".26"/>'
      '<stop offset=".3" stop-color="#fff" stop-opacity=".12"/>'
      '<stop offset=".62" stop-color="#fff" stop-opacity="0"/>'
      '<stop offset="1" stop-color="#000" stop-opacity=".3"/></linearGradient></defs>'
      '<g clip-path="url(#c)">'
      '<rect width="200" height="214" fill="$main"/>'
      '<g fill="${_hex(shirt.second.value)}">${_pattern(shirt.pattern)}</g>'
      '<path d="M0 0H60L48 84 39 104 0 110ZM200 0H140L152 84 161 104 200 110Z" fill="$sleeves"/>'
      // The cuffs.
      '<path d="M0 80 42 97 38 108-4 92ZM200 80 158 97 162 108 204 92Z" fill="$main"/>'
      // The shading.
      '<rect x="48" width="104" height="214" fill="url(#g)"/>'
      '<path d="M0 60 50 84V20L20 40ZM200 60 150 84V20L180 40Z" fill="#000" fill-opacity=".1"/>'
      '$details</g>'
      '<path d="M60 23 48 84M140 23 152 84" fill="none" stroke="#000" stroke-opacity=".22" stroke-width="3"/>'
      '<path d="M68 20Q100 40 132 20L126 15Q100 28 74 15Z" fill="$sleeves" stroke="$line" '
      'stroke-width="3" stroke-linejoin="round"/>'
      '<path d="$_outline" fill="none" stroke="$line" stroke-width="${isDetailed ? 4 : 7}" '
      'stroke-linejoin="round"/></svg>';
}

String _pattern(ShirtPattern pattern) => switch (pattern) {
  ShirtPattern.plain => '',
  ShirtPattern.stripes => [
    for (final x in [51, 79, 107, 135])
      '<rect x="$x" width="14" height="220"/>',
  ].join(),
  ShirtPattern.hoops => [
    for (final y in [47, 83, 119, 155, 191])
      '<rect y="$y" width="200" height="18"/>',
  ].join(),
  ShirtPattern.halves => '<rect x="100" width="100" height="220"/>',
  ShirtPattern.sash => '<path d="M40 40 76 14 160 176V214H140Z"/>',
  ShirtPattern.checks => [
    for (var row = 0; row < 8; row++)
      for (var column = 1 - row % 2; column < 8; column += 2)
        '<rect x="${column * 26 - 4}" y="${row * 26 + 4}" width="26" height="26"/>',
  ].join(),
  ShirtPattern.chevron => '<path d="M30 40 100 118 170 40V72L100 150 30 72Z"/>',
  ShirtPattern.band => '<rect y="92" width="200" height="38"/>',
  ShirtPattern.lightning =>
    '<path d="M0 104 34 84 62 112 90 82 118 112 146 82 172 108 200 88V128'
        'L172 146 146 120 118 150 90 120 62 150 34 122 0 142Z"/>',
  ShirtPattern.rays => [
    for (var i = 0; i < 12; i++)
      '<path d="M100 118 ${_onCircle(i * 30)} ${_onCircle(i * 30 + 15)}Z"/>',
  ].join(),
  // Those are images: scripts/ready_shirts.mjs.
  _ => '',
};

String _onCircle(int degrees) {
  final angle = degrees * pi / 180;
  return '${(100 + 260 * cos(angle)).toStringAsFixed(1)} '
      '${(118 + 260 * sin(angle)).toStringAsFixed(1)}';
}

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
