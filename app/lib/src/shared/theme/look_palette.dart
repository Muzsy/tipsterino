import 'package:flutter/material.dart';

/// Every colour of a look in one mode. Text must keep a contrast of 4.5:1 on the
/// colour it is named after.
@immutable
class LookPalette {
  const LookPalette({
    required this.brightness,
    required this.ground,
    required this.card,
    required this.cardBorder,
    required this.raised,
    required this.ink,
    required this.muted,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.link,
    required this.tint,
    required this.hero,
    required this.onHero,
    required this.heroFigure,
    required this.accent,
    required this.onAccent,
    required this.bar,
    required this.onBar,
    required this.nav,
    required this.onNav,
    required this.navSelected,
    required this.onNavSelected,
    required this.success,
    required this.error,
  });

  final Brightness brightness;

  /// Behind everything.
  final Color ground;
  final Color card;

  /// Edge of cards and thin dividers.
  final Color cardBorder;

  /// Surfaces that stand out from a card, such as an unselected button.
  final Color raised;
  final Color ink;
  final Color muted;

  /// Edge of fields and of outlined buttons.
  final Color line;

  /// Main button and a selected outcome.
  final Color primary;
  final Color onPrimary;

  /// Text that can be tapped.
  final Color link;

  /// Behind the user's own row, own messages and a selected quick choice.
  final Color tint;

  /// The one eye-catching block of a screen: expected winnings, a challenge.
  final Color hero;
  final Color onHero;

  /// The big number on [hero].
  final Color heroFigure;

  /// A second call to action beside the main one, such as the daily bonus.
  final Color accent;
  final Color onAccent;
  final Color bar;
  final Color onBar;
  final Color nav;
  final Color onNav;
  final Color navSelected;
  final Color onNavSelected;
  final Color success;
  final Color error;

  /// The same with another eye-catching block, for one that has its own colours.
  LookPalette withHero({
    required Color hero,
    required Color onHero,
    required Color heroFigure,
  }) => LookPalette(
    brightness: brightness,
    ground: ground,
    card: card,
    cardBorder: cardBorder,
    raised: raised,
    ink: ink,
    muted: muted,
    line: line,
    primary: primary,
    onPrimary: onPrimary,
    link: link,
    tint: tint,
    hero: hero,
    onHero: onHero,
    heroFigure: heroFigure,
    accent: accent,
    onAccent: onAccent,
    bar: bar,
    onBar: onBar,
    nav: nav,
    onNav: onNav,
    navSelected: navSelected,
    onNavSelected: onNavSelected,
    success: success,
    error: error,
  );
}
