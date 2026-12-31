import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Lelátó": an evening match in the stands. Petrol, coral, knitted hats, fans.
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
  duck: Color(0xFFFFE08A),
  duckLine: Color(0xFF0E2A33),
  friendScene: (ground: Color(0xFF17606F), text: Color(0xFFFFFFFF)),
  machineScene: (ground: Color(0xFFFF7D5E), text: Color(0xFF0E2A33)),
  cupScene: (ground: Color(0xFFFFD98A), text: Color(0xFF0E2A33)),
  penaltyScene: (ground: Color(0xFF1A6B50), text: Color(0xFFFFFFFF)),
  moreScene: (ground: Color(0xFF17606F), text: Color(0xFFFFFFFF)),
  lessScene: (ground: Color(0xFFC93D25), text: Color(0xFFFFFFFF)),
  pileSign: (ground: Color(0xFF0A1C22), text: Color(0xFFFFD98A)),
  teamSvg: _hat,
  teamAspectRatio: 60 / 56,
  teamHeight: 54,
);

const _dome = 'M9 44V33C9 19 18 11.5 30 11.5S51 19 51 33v11z';

/// A knitted hat with a bobble.
String _hat(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  final pattern = switch (colors.pattern) {
    TeamPattern.plain => '',
    TeamPattern.stripes => [
      for (final x in [15, 27, 39])
        '<rect x="$x" y="8" width="6" height="36" fill="$second"/>',
    ].join(),
    TeamPattern.hoops => [
      for (final y in [17, 29])
        '<rect x="6" y="$y" width="48" height="6" fill="$second"/>',
    ].join(),
    TeamPattern.sleeves =>
      '<path d="M6 8h13v36H6zM41 8h13v36H41z" fill="$second"/>',
  };
  final ribs = [for (var x = 12; x < 54; x += 6) 'M$x 41.5v11'].join();
  const outline = 'stroke="#0e2a33" stroke-opacity=".6" stroke-width="1.5"';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 60 56">'
      '<clipPath id="c"><path d="$_dome"/></clipPath>'
      '<g clip-path="url(#c)"><path d="$_dome" fill="$main"/>$pattern</g>'
      '<path d="$_dome" fill="none" $outline/>'
      '<circle cx="30" cy="8" r="7" fill="$second" $outline/>'
      '<rect x="5" y="40" width="50" height="14" rx="5" fill="$second" '
      '$outline/>'
      '<path d="$ribs" stroke="#0e2a33" stroke-opacity=".25" '
      'stroke-width="1.5"/></svg>';
}
