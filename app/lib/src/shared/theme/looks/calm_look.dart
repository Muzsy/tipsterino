import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Letisztult": quiet and grown-up. Grey, wine red, thin lines.
const calmLook = LookStyle(
  light: LookPalette(
    brightness: Brightness.light,
    ground: Color(0xFFF1F2F4),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE1E3E8),
    raised: Color(0xFFF1F2F4),
    ink: Color(0xFF1B1C21),
    muted: Color(0xFF5B5E69),
    line: Color(0xFFB4B8C2),
    primary: Color(0xFF7A1B3D),
    onPrimary: Color(0xFFFFFFFF),
    link: Color(0xFF7A1B3D),
    tint: Color(0xFFF4E3E9),
    hero: Color(0xFF7A1B3D),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFFFFD3DF),
    accent: Color(0xFF2C3140),
    onAccent: Color(0xFFFFFFFF),
    bar: Color(0xFFF1F2F4),
    onBar: Color(0xFF1B1C21),
    nav: Color(0xFFFFFFFF),
    onNav: Color(0xFF5B5E69),
    navSelected: Color(0xFF7A1B3D),
    onNavSelected: Color(0xFFFFFFFF),
    success: Color(0xFF1C6B45),
    error: Color(0xFFB3261E),
  ),
  dark: LookPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF15161A),
    card: Color(0xFF1F2026),
    cardBorder: Color(0xFF30323B),
    raised: Color(0xFF2A2C34),
    ink: Color(0xFFF3F3F6),
    muted: Color(0xFFB0B3BF),
    line: Color(0xFF666A78),
    primary: Color(0xFFF2A7BD),
    onPrimary: Color(0xFF2A0713),
    link: Color(0xFFF2A7BD),
    tint: Color(0xFF43262F),
    hero: Color(0xFF5E1630),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFFFFD3DF),
    accent: Color(0xFFD5D8E2),
    onAccent: Color(0xFF15161A),
    bar: Color(0xFF15161A),
    onBar: Color(0xFFF3F3F6),
    nav: Color(0xFF1B1C21),
    onNav: Color(0xFFB0B3BF),
    navSelected: Color(0xFFF2A7BD),
    onNavSelected: Color(0xFF2A0713),
    success: Color(0xFF86D9AC),
    error: Color(0xFFFFB4AB),
  ),
  displayFont: 'Bricolage Grotesque',
  bodyFont: 'Figtree',
  displayHeight: 1.12,
  cardRadius: 18,
  controlRadius: 24,
  cardBorderWidth: 0,
  coin: Color(0xFF7A1B3D),
  onCoin: Color(0xFFFFFFFF),
  duck: Color(0xFFFFE3A1),
  duckLine: Color(0xFF3A0D1D),
  friendScene: (ground: Color(0xFF7A1B3D), text: Color(0xFFFFFFFF)),
  machineScene: (ground: Color(0xFF2C3140), text: Color(0xFFFFFFFF)),
  cupScene: (ground: Color(0xFFE3C27E), text: Color(0xFF1B1C21)),
  penaltyScene: (ground: Color(0xFF5A112B), text: Color(0xFFFFFFFF)),
  moreScene: (ground: Color(0xFF7A1B3D), text: Color(0xFFFFFFFF)),
  lessScene: (ground: Color(0xFF2C3140), text: Color(0xFFFFFFFF)),
  pileSign: (ground: Color(0xFF5A112B), text: Color(0xFFE3C27E)),
  teamSvg: _flag,
  teamAspectRatio: 1.3,
  teamHeight: 34,
);

String _flag(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  final pattern = switch (colors.pattern) {
    TeamPattern.plain => '<path d="M52 0 0 40h52z" fill="$second"/>',
    TeamPattern.stripes =>
      '<path d="M10.4 0h10.4v40H10.4zM31.2 0h10.4v40H31.2z" '
          'fill="$second"/>',
    TeamPattern.hoops => '<path d="M0 13.3h52v13.4H0z" fill="$second"/>',
    TeamPattern.sleeves =>
      '<path d="M0 0h13v40H0zM39 0h13v40H39z" fill="$second"/>',
  };
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 52 40">'
      '<clipPath id="c"><rect width="52" height="40" rx="8"/></clipPath>'
      '<g clip-path="url(#c)">'
      '<rect width="52" height="40" fill="$main"/>$pattern</g>'
      '<rect x=".75" y=".75" width="50.5" height="38.5" rx="7.25" '
      'fill="none" stroke="#1b1c21" stroke-opacity=".22" '
      'stroke-width="1.5"/></svg>';
}
