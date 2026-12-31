import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Játékterem": an old arcade machine. Square pixels, neon on violet.
const arcadeLook = LookStyle(
  light: LookPalette(
    brightness: Brightness.light,
    ground: Color(0xFFE3E0F7),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFB9B2E6),
    raised: Color(0xFFEFEDFB),
    ink: Color(0xFF1C1440),
    muted: Color(0xFF544B80),
    line: Color(0xFF8A7FC4),
    primary: Color(0xFF4A2BD6),
    onPrimary: Color(0xFFFFFFFF),
    link: Color(0xFF4A2BD6),
    tint: Color(0xFFDCD4FF),
    hero: Color(0xFF1C1440),
    onHero: Color(0xFFF1EEFF),
    heroFigure: Color(0xFF5CF2A0),
    accent: Color(0xFF0B7A75),
    onAccent: Color(0xFFFFFFFF),
    bar: Color(0xFF1C1440),
    onBar: Color(0xFFF1EEFF),
    nav: Color(0xFFFFFFFF),
    onNav: Color(0xFF544B80),
    navSelected: Color(0xFF5CF2A0),
    onNavSelected: Color(0xFF1C1440),
    success: Color(0xFF12683F),
    error: Color(0xFFB3205A),
  ),
  dark: LookPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF120C2C),
    card: Color(0xFF1E1646),
    cardBorder: Color(0xFF3B2F78),
    raised: Color(0xFF2A2060),
    ink: Color(0xFFF1EEFF),
    muted: Color(0xFFB9B0E8),
    line: Color(0xFF7466C2),
    primary: Color(0xFF5CF2A0),
    onPrimary: Color(0xFF120C2C),
    link: Color(0xFF6FE3F5),
    tint: Color(0xFF34287A),
    hero: Color(0xFF3A1F9E),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFF5CF2A0),
    accent: Color(0xFFFF7AC0),
    onAccent: Color(0xFF120C2C),
    bar: Color(0xFF0B0720),
    onBar: Color(0xFFF1EEFF),
    nav: Color(0xFF0B0720),
    onNav: Color(0xFFB9B0E8),
    navSelected: Color(0xFF5CF2A0),
    onNavSelected: Color(0xFF120C2C),
    success: Color(0xFF5CF2A0),
    error: Color(0xFFFF9DB5),
  ),
  displayFont: 'Jersey 15',
  displayScale: 1.15,
  numberWeight: FontWeight.w400,
  bodyFont: 'Chakra Petch',
  displayHeight: 1.15,
  cardRadius: 0,
  controlRadius: 0,
  cardBorderWidth: 2,
  coin: Color(0xFFFFC83D),
  onCoin: Color(0xFF1C1440),
  duck: Color(0xFFFFD93D),
  duckLine: Color(0xFF1C1440),
  friendScene: (ground: Color(0xFF4A2BD6), text: Color(0xFFFFFFFF)),
  machineScene: (ground: Color(0xFF1C1440), text: Color(0xFFFFFFFF)),
  cupScene: (ground: Color(0xFF0B6B66), text: Color(0xFFFFFFFF)),
  penaltyScene: (ground: Color(0xFF0B6B66), text: Color(0xFFFFFFFF)),
  moreScene: (ground: Color(0xFF4A2BD6), text: Color(0xFFFFFFFF)),
  lessScene: (ground: Color(0xFFD12A63), text: Color(0xFFFFFFFF)),
  pileSign: (ground: Color(0xFF120C2C), text: Color(0xFF5CF2A0)),
  teamSvg: _pixelShirt,
  teamAspectRatio: 13 / 12,
  teamHeight: 52,
);

/// `#` is the shirt, `+` its sleeves.
const _pixels = [
  '..###...###..',
  '.+###...###+.',
  '++#########++',
  '++#########++',
  '++#########++',
  '.+#########+.',
  '..#########..',
  '..#########..',
  '..#########..',
  '..#########..',
  '..#########..',
  '..#########..',
];

String _pixelShirt(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  bool isSecond(int x, int y, bool isSleeve) => switch (colors.pattern) {
    TeamPattern.plain => false,
    TeamPattern.stripes => !isSleeve && x.isOdd,
    TeamPattern.hoops => !isSleeve && y % 4 >= 2,
    TeamPattern.sleeves => isSleeve,
  };
  final squares = [
    for (final (y, row) in _pixels.indexed)
      for (final (x, pixel) in row.split('').indexed)
        if (pixel != '.')
          '<path d="M$x ${y}h1.02v1.02h-1.02z" '
              'fill="${isSecond(x, y, pixel == '+') ? second : main}"/>',
  ].join();
  final outline = [
    for (final (y, row) in _pixels.indexed)
      for (final (x, pixel) in row.split('').indexed)
        if (pixel != '.') 'M${x - 0.35} ${y - 0.35}h1.7v1.7h-1.7z',
  ].join();
  return '<svg xmlns="http://www.w3.org/2000/svg" '
      'viewBox="-0.5 -0.5 14 13"><path d="$outline" fill="#8a7fc4"/>'
      '$squares<path d="M10 2h1v10h-1z" opacity=".2"/></svg>';
}
