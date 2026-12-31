import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Gombfoci": button football on the carpet. Baize green, red, round discs.
const buttonsLook = LookStyle(
  light: LookPalette(
    brightness: Brightness.light,
    ground: Color(0xFFDCEBDD),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFBFD8C3),
    raised: Color(0xFFEAF3EA),
    ink: Color(0xFF14301F),
    muted: Color(0xFF48604F),
    line: Color(0xFF86A88D),
    primary: Color(0xFFB3202C),
    onPrimary: Color(0xFFFFFFFF),
    link: Color(0xFF1B6B3A),
    tint: Color(0xFFF9DDDC),
    hero: Color(0xFF1B6B3A),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFFFFE08A),
    accent: Color(0xFF8A4B1F),
    onAccent: Color(0xFFFFFFFF),
    bar: Color(0xFF14502B),
    onBar: Color(0xFFFFFFFF),
    nav: Color(0xFFFFFFFF),
    onNav: Color(0xFF48604F),
    navSelected: Color(0xFF1B6B3A),
    onNavSelected: Color(0xFFFFFFFF),
    success: Color(0xFF17683A),
    error: Color(0xFFB3202C),
  ),
  dark: LookPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF0D2417),
    card: Color(0xFF16351F),
    cardBorder: Color(0xFF27513A),
    raised: Color(0xFF1F452C),
    ink: Color(0xFFF1F8F1),
    muted: Color(0xFFA9C9B0),
    line: Color(0xFF5C8D6B),
    primary: Color(0xFFFF8A83),
    onPrimary: Color(0xFF2B0608),
    link: Color(0xFF8EDDA6),
    tint: Color(0xFF2B4A33),
    hero: Color(0xFF1B6B3A),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFFFFE08A),
    accent: Color(0xFFE9B27A),
    onAccent: Color(0xFF2A1505),
    bar: Color(0xFF0A1C12),
    onBar: Color(0xFFF1F8F1),
    nav: Color(0xFF0A1C12),
    onNav: Color(0xFFA9C9B0),
    navSelected: Color(0xFF8EDDA6),
    onNavSelected: Color(0xFF0D2417),
    success: Color(0xFF8EDDA6),
    error: Color(0xFFFFB0A8),
  ),
  displayFont: 'Rokkitt',
  bodyFont: 'Cabin',
  displayHeight: 1.1,
  cardRadius: 16,
  controlRadius: 24,
  cardBorderWidth: 0,
  coin: Color(0xFFC98A3C),
  onCoin: Color(0xFF2A1505),
  duck: Color(0xFFF9D050),
  duckLine: Color(0xFF5A2C0C),
  friendScene: (ground: Color(0xFF1B6B3A), text: Color(0xFFFFFFFF)),
  machineScene: (ground: Color(0xFFB3202C), text: Color(0xFFFFFFFF)),
  cupScene: (ground: Color(0xFF8A4B1F), text: Color(0xFFFFFFFF)),
  penaltyScene: (ground: Color(0xFF1D6F3C), text: Color(0xFFFFFFFF)),
  moreScene: (ground: Color(0xFF1B6B3A), text: Color(0xFFFFFFFF)),
  lessScene: (ground: Color(0xFFB3202C), text: Color(0xFFFFFFFF)),
  pileSign: (ground: Color(0xFFF0C64A), text: Color(0xFF3B1D09)),
  teamSvg: _button,
  teamAspectRatio: 1,
  teamHeight: 54,
);

String _button(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  final pattern = switch (colors.pattern) {
    TeamPattern.plain => '',
    TeamPattern.stripes => [
      for (final x in [16, 29, 42])
        '<rect x="$x" y="10" width="6" height="44" fill="$second"/>',
    ].join(),
    TeamPattern.hoops => [
      for (final y in [16, 29, 42])
        '<rect x="10" y="$y" width="44" height="6" fill="$second"/>',
    ].join(),
    TeamPattern.sleeves =>
      '<path d="M10 10h12v44H10zM42 10h12v44H42z" fill="$second"/>',
  };
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
      '<ellipse cx="33" cy="36" rx="29" ry="28" opacity=".22"/>'
      '<circle cx="32" cy="31" r="29" fill="$main"/>'
      '<circle cx="32" cy="31" r="28.5" fill="none" stroke="#000" '
      'stroke-opacity=".35"/>'
      '<circle cx="32" cy="31" r="23" fill="$second"/>'
      '<clipPath id="c"><circle cx="32" cy="31" r="20.5"/></clipPath>'
      '<g clip-path="url(#c)">'
      '<circle cx="32" cy="31" r="20.5" fill="$main"/>$pattern</g>'
      '<circle cx="32" cy="31" r="20.5" fill="none" stroke="#000" '
      'stroke-opacity=".3" stroke-width="1.5"/>'
      '<path d="M10 23a24 24 0 0 1 15-14" fill="none" stroke="#fff" '
      'stroke-opacity=".7" stroke-width="3" stroke-linecap="round"/></svg>';
}
