import 'dart:math';
import 'dart:ui';

import '../domain/shirt.dart';
import 'shirt_colors.dart';

/// Size of the drawing below.
const shirtDrawingSize = Size(200, 214);

const _outline =
    'M68 20 34 34Q24 39 20 50L6 88 39 102 48 84V196Q100 210 152 196V84'
    'L161 102 194 88 180 50Q176 39 166 34L132 20Q100 40 68 20Z';

/// The back of a shirt as SVG, without the name and the number. [isDetailed] adds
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
      '${shirt.pattern.isReadyMade ? _ready(shirt.pattern) : '<rect width="200" height="214" fill="$main"/>'
                '<g fill="${_hex(shirt.second.value)}">${_pattern(shirt.pattern)}</g>'
                '<path d="M0 0H60L48 84 39 104 0 110ZM200 0H140L152 84 161 104 200 110Z" fill="$sleeves"/>'}'
      // The cuffs.
      '<path d="M0 80 42 97 38 108-4 92ZM200 80 158 97 162 108 204 92Z" '
      'fill="${shirt.pattern.isReadyMade ? sleeves : main}"/>'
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
  _ => '',
};

/// The whole shirt, with its sleeves.
String _ready(ShirtPattern pattern) {
  final colors = [for (final color in readyShirtColors(pattern)) _hex(color)];
  String back(List<String> colors, {String direction = 'x2="0" y2="1"'}) =>
      '<defs><linearGradient id="b" $direction>'
      '${[for (final (i, color) in colors.indexed) '<stop offset="${i / (colors.length - 1)}" stop-color="$color"/>'].join()}'
      '</linearGradient></defs><rect width="200" height="214" fill="url(#b)"/>';
  return switch (pattern) {
    ShirtPattern.tiger => back(colors.sublist(0, 2)) + _tiger(colors[2]),
    ShirtPattern.retro => back(colors.sublist(0, 2)) + _retro(colors),
    ShirtPattern.flames => back(colors.sublist(0, 2)) + _flames(colors),
    ShirtPattern.galaxy =>
      back(colors.sublist(0, 3), direction: 'x2="1" y2="1"') + _galaxy(colors),
    ShirtPattern.ice => _ice(readyShirtColors(pattern)),
    ShirtPattern.nineties =>
      '<rect width="200" height="214" fill="${colors[0]}"/>${_nineties(colors)}',
    _ => '',
  };
}

/// Stripes that get thinner from the sides to the middle.
String _tiger(String color) {
  final stripes = StringBuffer();
  void stripe(double x, double y, double length, double thickness) {
    final end = x + length;
    stripes.write(
      '<path d="M$x ${y}C${x + length * 0.35} ${y - 7} ${x + length * 0.7} ${y + 5} $end ${y + 17}'
      'C${x + length * 0.66} ${y + 14} ${x + length * 0.36} ${y + thickness + 1} $x ${y + thickness}Z"/>',
    );
  }

  for (final (i, y) in [92.0, 113.0, 134.0, 155.0, 176.0, 195.0].indexed) {
    stripe(44, y, i.isEven ? 42 : 27, i.isEven ? 11 : 8);
  }
  stripe(56, 22, 34, 9);
  stripe(52, 45, 26, 8);
  stripe(50, 66, 40, 10);
  stripe(18, 36, 30, 8);
  stripe(10, 56, 34, 9);
  stripe(2, 76, 32, 8);
  return '<g fill="$color">$stripes'
      '<g transform="translate(200 5) scale(-1 1)">$stripes</g></g>';
}

String _retro(List<String> colors) => [
  for (final (i, color) in colors.sublist(2).indexed)
    '<path d="M-10 ${116 + i * 15}C50 ${120 + i * 15} 84 ${88 + i * 15} 112 ${62 + i * 15}'
        'S170 ${20 + i * 15} 210 ${18 + i * 15}" fill="none" stroke="$color" stroke-width="15.6"/>',
].join();

/// Tongues of fire from the hem and from the cuffs.
String _flames(List<String> colors) {
  String fire(double from, double to, double base, List<double> heights) {
    final half = (to - from) / heights.length / 2;
    final path = StringBuffer('M$from 230V$base');
    for (final (i, height) in heights.indexed) {
      final x = from + half * (2 * i + 1);
      final top = base - height;
      final lean = i.isEven ? 7 : -7;
      path.write(
        'C${x - half} ${base - height * 0.45} ${x + lean * 1.6} ${base - height * 0.5} ${x + lean} $top'
        'C${x + lean * 2.6} ${base - height * 0.62} ${x + half} ${base - height * 0.42} ${x + half} $base',
      );
    }
    return '${path}V230Z';
  }

  return [
    for (final (i, scale) in [1.0, 0.72, 0.42].indexed) ...[
      '<path fill="${colors[2 + i]}" d="${fire(44, 156, 196.0 + i * 5, [
        for (final h in [78.0, 112.0, 70.0, 104.0, 84.0]) h * scale,
      ])}"/>',
      '<g fill="${colors[2 + i]}"><path d="${fire(-4, 40, 100.0 + i * 3, [
            for (final h in [30.0, 48.0, 36.0]) h * scale,
          ])}V130H0Z" transform="rotate(20 40 100)"/>'
          '<path d="${fire(160, 204, 100.0 + i * 3, [
            for (final h in [36.0, 48.0, 30.0]) h * scale,
          ])}" transform="rotate(-20 160 100)"/></g>',
    ],
  ].join();
}

String _galaxy(List<String> colors) {
  final random = Random(11);
  String sparkle(double x, double y, double size) =>
      '<path fill="${colors[5]}" d="M$x ${y - size}Q$x $y ${x + size} ${y}Q$x $y $x ${y + size}'
      'Q$x $y ${x - size} ${y}Q$x $y $x ${y - size}Z"/>';
  final clouds = [
    (150, 60, 70, colors[3]),
    (60, 150, 74, colors[2]),
    (40, 50, 48, colors[3]),
  ];
  return '<defs>${[for (final (i, cloud) in clouds.indexed) '<radialGradient id="n$i"><stop offset="0" stop-color="${cloud.$4}" stop-opacity=".62"/>'
            '<stop offset="1" stop-color="${cloud.$4}" stop-opacity="0"/></radialGradient>'].join()}</defs>'
      '${[for (final (i, cloud) in clouds.indexed) '<circle cx="${cloud.$1}" cy="${cloud.$2}" r="${cloud.$3}" fill="url(#n$i)"/>'].join()}'
      '${[for (var i = 0; i < 70; i++) '<circle cx="${(random.nextDouble() * 200).toStringAsFixed(1)}" cy="${(random.nextDouble() * 214).toStringAsFixed(1)}" '
            'r="${(0.6 + random.nextDouble() * 1.1).toStringAsFixed(1)}" fill="${colors[5]}"/>'].join()}'
      '${sparkle(62, 104, 9)}${sparkle(142, 92, 7)}${sparkle(30, 66, 7)}${sparkle(172, 62, 9)}${sparkle(98, 186, 7)}'
      // A planet with its ring.
      '<g transform="rotate(-20 126 172)"><circle cx="126" cy="172" r="15" fill="${colors[4]}"/>'
      '<path d="M111 170Q126 178 141 170" fill="none" stroke="#fff" stroke-opacity=".5" stroke-width="3"/>'
      '<path d="M112 166C94 170 96 180 126 180S158 170 140 166" fill="none" stroke="${colors[3]}" stroke-width="4" stroke-linecap="round"/></g>';
}

/// Splinters, lighter towards the shoulders.
String _ice(List<Color> colors) {
  final random = Random(5);
  const columns = 7;
  const rows = 8;
  final points = [
    for (var row = 0; row <= rows; row++)
      for (var column = 0; column <= columns; column++)
        Offset(
          column * 200 / columns + (random.nextDouble() - 0.5) * 22,
          row * 214 / rows + (random.nextDouble() - 0.5) * 20,
        ),
  ];
  String splinter(Offset a, Offset b, Offset c) {
    final depth = (a.dy + b.dy + c.dy) / 3 / 214;
    final shade = depth * 0.8 + (random.nextDouble() - 0.5) * 0.42;
    final color = _hex(
      Color.lerp(colors.first, colors.last, shade.clamp(0, 1))!,
    );
    final corners = [
      for (final point in [a, b, c])
        '${point.dx.toStringAsFixed(1)} ${point.dy.toStringAsFixed(1)}',
    ].join(' ');
    return '<path d="M${corners}Z" fill="$color" stroke="$color" stroke-width=".8"/>';
  }

  return '<rect width="200" height="214" fill="${_hex(colors.last)}"/>${[
    for (var row = 0; row < rows; row++)
      for (var column = 0; column < columns; column++)
        if (row * (columns + 1) + column case final i) ...[splinter(points[i], points[i + 1], points[i + columns + 1]), splinter(points[i + 1], points[i + columns + 1], points[i + columns + 2])],
  ].join()}';
}

/// The loud shapes of the goalkeepers of the time.
String _nineties(List<String> colors) =>
    '<path d="M-10 0H96L60 66 88 92 30 150-10 128ZM210 96 150 120 172 158 118 176 140 230H210Z" fill="${colors[1]}"/>'
    '<path d="M210 10 128 26 158 62 112 84 210 92ZM-10 170 66 150 54 184 102 196 84 230H-10Z" fill="${colors[2]}"/>'
    '<g fill="none" stroke="${colors[3]}" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">'
    '<path d="M50 40 66 56 50 72 66 88 50 104"/><path d="M116 190 130 178 142 192 156 180"/>'
    '<path d="M168 40 180 54 168 68 184 82"/><path d="M8 56 22 64 14 78 30 86"/></g>'
    '<g fill="${colors[4]}">${[for (var row = 0; row < 4; row++)
      for (var column = 0; column < 5; column++) '<circle cx="${62 + column * 9 + row % 2 * 4.5}" cy="${128 + row * 8}" r="2.4"/>'
            '<circle cx="${108 + column * 9 + row % 2 * 4.5}" cy="${34 + row * 8}" r="2.4"/>'].join()}</g>'
    '<path d="M104 150 132 132 126 164Z" fill="${colors[3]}"/>'
    '<circle cx="80" cy="190" r="9" fill="none" stroke="#fff" stroke-width="5"/>'
    '<circle cx="138" cy="106" r="8" fill="none" stroke="#fff" stroke-width="5"/>';

String _onCircle(int degrees) {
  final angle = degrees * pi / 180;
  return '${(100 + 260 * cos(angle)).toStringAsFixed(1)} '
      '${(118 + 260 * sin(angle)).toStringAsFixed(1)}';
}

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
