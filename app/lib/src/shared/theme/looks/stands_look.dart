import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Lelátó": an evening match in the stands. Petrol, coral, scarves, fans.
const standsLook = LookStyle(
  light: LookPalette(
    brightness: Brightness.light,
    ground: Color(0xFFE9F2F4),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFCFE0E3),
    raised: Color(0xFFE1EDF0),
    ink: Color(0xFF0E2A33),
    muted: Color(0xFF45616A),
    line: Color(0xFF8FB0B7),
    primary: Color(0xFFFF7D5E),
    onPrimary: Color(0xFF0E2A33),
    link: Color(0xFF17606F),
    tint: Color(0xFFFFE0D8),
    hero: Color(0xFF17404C),
    onHero: Color(0xFFF3F8F6),
    heroFigure: Color(0xFFFFD98A),
    accent: Color(0xFFFFD98A),
    onAccent: Color(0xFF0E2A33),
    bar: Color(0xFF17404C),
    onBar: Color(0xFFF3F8F6),
    nav: Color(0xFFFFFFFF),
    onNav: Color(0xFF45616A),
    navSelected: Color(0xFFFF7D5E),
    onNavSelected: Color(0xFF0E2A33),
    success: Color(0xFF17683A),
    error: Color(0xFFB3261E),
  ),
  dark: LookPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF0E2A33),
    card: Color(0xFF17404C),
    cardBorder: Color(0xFF2A5C69),
    raised: Color(0xFF22535F),
    ink: Color(0xFFF3F8F6),
    muted: Color(0xFFA9C8CD),
    line: Color(0xFF5E8D98),
    primary: Color(0xFFFF7D5E),
    onPrimary: Color(0xFF0E2A33),
    link: Color(0xFF8FD6EA),
    tint: Color(0xFF265766),
    hero: Color(0xFF22535F),
    onHero: Color(0xFFF3F8F6),
    heroFigure: Color(0xFFFFD98A),
    accent: Color(0xFFFFD98A),
    onAccent: Color(0xFF0E2A33),
    bar: Color(0xFF123440),
    onBar: Color(0xFFF3F8F6),
    nav: Color(0xFF0A1F26),
    onNav: Color(0xFFA9C8CD),
    navSelected: Color(0xFFFF7D5E),
    onNavSelected: Color(0xFF0E2A33),
    success: Color(0xFF8FE0B0),
    error: Color(0xFFFFB3A6),
  ),
  displayFont: 'Barlow Condensed',
  bodyFont: 'Barlow',
  displayHeight: 1.1,
  cardRadius: 14,
  controlRadius: 10,
  cardBorderWidth: 0,
  coin: Color(0xFFFFD98A),
  onCoin: Color(0xFF0E2A33),
  teamSvg: _scarf,
  teamAspectRatio: 3.4,
  teamHeight: 28,
);

String _scarf(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  final pattern = switch (colors.pattern) {
    TeamPattern.plain => '',
    TeamPattern.stripes => [
      for (var x = 14; x < 96; x += 20)
        '<rect x="$x" width="9" height="30" fill="$second"/>',
    ].join(),
    TeamPattern.hoops => [
      for (var x = 14; x < 96; x += 28)
        '<rect x="$x" width="14" height="30" fill="$second"/>',
    ].join(),
    TeamPattern.sleeves =>
      '<path d="M6 0h90v7H6zM6 23h90v7H6z" fill="$second"/>',
  };
  final fringe = [
    for (var i = 0; i < 6; i++)
      '<path d="M0 ${3 + i * 5}h6M96 ${3 + i * 5}h6" '
          'stroke="${i.isEven ? main : second}" stroke-width="3"/>',
  ].join();
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 102 30">'
      '$fringe<rect x="6" width="90" height="30" fill="$main"/>$pattern'
      '<path d="M6 25h90v5H6z" opacity=".16"/>'
      '<rect x="6.5" y=".5" width="89" height="29" fill="none" '
      'stroke="#0e2a33" stroke-opacity=".35"/></svg>';
}
