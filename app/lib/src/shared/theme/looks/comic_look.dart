import 'package:flutter/material.dart';

import '../app_look.dart';
import '../look_palette.dart';
import '../team_colors.dart';

/// "Képregény": a comic book. Black outlines, dots, masked heroes.
const comicLook = LookStyle(
  light: LookPalette(
    brightness: Brightness.light,
    ground: Color(0xFFCDEBFA),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFF111111),
    raised: Color(0xFFE8F5FC),
    ink: Color(0xFF111111),
    muted: Color(0xFF3D4A55),
    line: Color(0xFF111111),
    primary: Color(0xFFFF4B8B),
    onPrimary: Color(0xFF111111),
    link: Color(0xFF8A1150),
    tint: Color(0xFFFFD9E7),
    hero: Color(0xFF6A2BC2),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFFFFE94A),
    accent: Color(0xFFFFE94A),
    onAccent: Color(0xFF111111),
    bar: Color(0xFF6A2BC2),
    onBar: Color(0xFFFFFFFF),
    nav: Color(0xFFFFFFFF),
    onNav: Color(0xFF3D4A55),
    navSelected: Color(0xFFFFE94A),
    onNavSelected: Color(0xFF111111),
    success: Color(0xFF0F6B35),
    error: Color(0xFFB01020),
  ),
  dark: LookPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF17122B),
    card: Color(0xFF241C40),
    cardBorder: Color(0xFFF4F0FF),
    raised: Color(0xFF33285A),
    ink: Color(0xFFF7F4FF),
    muted: Color(0xFFC3B9E6),
    line: Color(0xFFF4F0FF),
    primary: Color(0xFFFF6FA3),
    onPrimary: Color(0xFF111111),
    link: Color(0xFFFF9CC2),
    tint: Color(0xFF4A2A5E),
    hero: Color(0xFF6A2BC2),
    onHero: Color(0xFFFFFFFF),
    heroFigure: Color(0xFFFFE94A),
    accent: Color(0xFFFFE94A),
    onAccent: Color(0xFF111111),
    bar: Color(0xFF0E0A1D),
    onBar: Color(0xFFF7F4FF),
    nav: Color(0xFF0E0A1D),
    onNav: Color(0xFFC3B9E6),
    navSelected: Color(0xFFFFE94A),
    onNavSelected: Color(0xFF111111),
    success: Color(0xFF8CE8A8),
    error: Color(0xFFFFABB2),
  ),
  displayFont: 'Kanit',
  displayScale: 0.88,
  bodyFont: 'Comic Neue',
  displayHeight: 1.15,
  cardRadius: 6,
  controlRadius: 6,
  cardBorderWidth: 2.5,
  outlineWidth: 2.5,
  coin: Color(0xFFFFE94A),
  onCoin: Color(0xFF111111),
  duck: Color(0xFFFFE94A),
  duckLine: Color(0xFF111111),
  friendScene: (ground: Color(0xFF8FD9FF), text: Color(0xFF111111)),
  machineScene: (ground: Color(0xFFFF6FA3), text: Color(0xFF111111)),
  cupScene: (ground: Color(0xFF6A2BC2), text: Color(0xFFFFFFFF)),
  penaltyScene: (ground: Color(0xFF1D6F3C), text: Color(0xFFFFFFFF)),
  moreScene: (ground: Color(0xFF1272BC), text: Color(0xFFFFFFFF)),
  lessScene: (ground: Color(0xFFD0206A), text: Color(0xFFFFFFFF)),
  pileSign: (ground: Color(0xFFFFE94A), text: Color(0xFF111111)),
  teamSvg: _pennant,
  teamAspectRatio: 60 / 62,
  teamHeight: 56,
);

const _shape = 'M4 5h52v32L30 59 4 37z';

String _pennant(TeamColors colors) {
  final main = svgColor(colors.main);
  final second = svgColor(colors.second);
  final pattern = switch (colors.pattern) {
    TeamPattern.plain => '<path d="M0 0h60v13H0z" fill="$second"/>',
    TeamPattern.stripes => [
      for (final x in [13, 27, 41])
        '<rect x="$x" width="7" height="62" fill="$second"/>',
    ].join(),
    TeamPattern.hoops => [
      for (final y in [14, 30, 46])
        '<rect y="$y" width="60" height="8" fill="$second"/>',
    ].join(),
    TeamPattern.sleeves =>
      '<path d="M0 0h16v62H0zM44 0h16v62H44z" fill="$second"/>',
  };
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 60 62">'
      '<clipPath id="c"><path d="$_shape"/></clipPath>'
      '<g clip-path="url(#c)"><path d="$_shape" fill="$main"/>$pattern'
      '<path d="M44 0h16v62H30z" opacity=".16"/></g>'
      '<path d="$_shape" fill="none" stroke="#fff" stroke-width="6.5" '
      'stroke-linejoin="round"/>'
      '<path d="$_shape" fill="none" stroke="#111" stroke-width="3.5" '
      'stroke-linejoin="round"/></svg>';
}
