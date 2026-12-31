import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Matricás": a sticker album. Yellow, blue, round corners, shirts, animals.
const stickersLook = LookStyle(
  light: LookPalette(
    brightness: Brightness.light,
    ground: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE2E6F5),
    raised: Color(0xFFF1F4FC),
    ink: Color(0xFF14204A),
    muted: Color(0xFF505A80),
    line: Color(0xFFC9D0EA),
    primary: Color(0xFF1F3FD1),
    onPrimary: Color(0xFFFFFFFF),
    link: Color(0xFF1F3FD1),
    tint: Color(0xFFDFE6FF),
    hero: Color(0xFFFFD02E),
    onHero: Color(0xFF14204A),
    heroFigure: Color(0xFF14204A),
    accent: Color(0xFFD2301B),
    onAccent: Color(0xFFFFFFFF),
    bar: Color(0xFFFFD02E),
    onBar: Color(0xFF14204A),
    nav: Color(0xFFFFFFFF),
    onNav: Color(0xFF505A80),
    navSelected: Color(0xFFFFD02E),
    onNavSelected: Color(0xFF14204A),
    success: Color(0xFF17683A),
    error: Color(0xFFB3261E),
  ),
  dark: LookPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF10183A),
    card: Color(0xFF18224C),
    cardBorder: Color(0xFF2A3768),
    raised: Color(0xFF24305F),
    ink: Color(0xFFF4F6FF),
    muted: Color(0xFFAEB9E2),
    line: Color(0xFF5566A3),
    primary: Color(0xFF9DB2FF),
    onPrimary: Color(0xFF10183A),
    link: Color(0xFFB4C3FF),
    tint: Color(0xFF2C3A75),
    hero: Color(0xFFFFD02E),
    onHero: Color(0xFF14204A),
    heroFigure: Color(0xFF14204A),
    accent: Color(0xFFFF8570),
    onAccent: Color(0xFF10183A),
    bar: Color(0xFF0B1130),
    onBar: Color(0xFFFFD02E),
    nav: Color(0xFF0B1130),
    onNav: Color(0xFFAEB9E2),
    navSelected: Color(0xFFFFD02E),
    onNavSelected: Color(0xFF14204A),
    success: Color(0xFF7FDCA0),
    error: Color(0xFFFFB4A9),
  ),
  displayFont: 'Baloo 2',
  bodyFont: 'Nunito Sans',
  displayHeight: 1.15,
  cardRadius: 20,
  controlRadius: 14,
  cardBorderWidth: 2,
  coin: Color(0xFFFFC21A),
  onCoin: Color(0xFF14204A),
  duck: Color(0xFFFFE14A),
  duckLine: Color(0xFF14204A),
  friendScene: (ground: Color(0xFF1F3FD1), text: Color(0xFFFFFFFF)),
  machineScene: (ground: Color(0xFFD2301B), text: Color(0xFFFFFFFF)),
  cupScene: (ground: Color(0xFFFFD02E), text: Color(0xFF14204A)),
  penaltyScene: (ground: Color(0xFF1D6F3C), text: Color(0xFFFFFFFF)),
  moreScene: (ground: Color(0xFF1F3FD1), text: Color(0xFFFFFFFF)),
  lessScene: (ground: Color(0xFFD2301B), text: Color(0xFFFFFFFF)),
  pileSign: (ground: Color(0xFFFFFFFF), text: Color(0xFF14204A)),
  teamSvg: _shirt,
  teamAspectRatio: 64 / 62,
  teamHeight: 56,
);

const _shape = 'M20 6 5 14l5 15 7-3v30h30V26l7 3 5-15-15-8q-12 10-24 0z';

String _shirt(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  final pattern = switch (colors.pattern) {
    TeamPattern.plain => '',
    TeamPattern.stripes => [
      for (final x in [19, 29.5, 40])
        '<rect x="$x" width="5" height="62" fill="$second"/>',
    ].join(),
    TeamPattern.hoops => [
      for (final y in [22, 34, 46])
        '<rect x="16" y="$y" width="32" height="6" fill="$second"/>',
    ].join(),
    TeamPattern.sleeves =>
      '<path d="M0 0h16.5v62H0zM47.5 0H64v62H47.5z" fill="$second"/>',
  };
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 62">'
      '<path d="$_shape" transform="translate(0 1.5)" fill="#14204a" '
      'stroke="#14204a" stroke-width="7" stroke-linejoin="round" '
      'opacity=".16"/>'
      '<path d="$_shape" fill="#fff" stroke="#fff" stroke-width="7" '
      'stroke-linejoin="round"/>'
      '<clipPath id="c"><path d="$_shape"/></clipPath>'
      '<g clip-path="url(#c)"><path d="$_shape" fill="$main"/>$pattern</g>'
      '<path d="$_shape" fill="none" stroke="#14204a" stroke-opacity=".35"/>'
      '</svg>';
}
