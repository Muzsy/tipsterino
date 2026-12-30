import 'package:flutter/painting.dart';

/// Colours inside the drawings, the same in every look.
abstract final class SceneInk {
  static const white = Color(0xFFFFFFFF);

  /// Under white on a drawing.
  static const shadow = Color(0x88000000);

  /// Around what is chosen in a drawing.
  static const chosen = Color(0xFFFFE94A);

  /// The text of a speech bubble.
  static const speech = Color(0xFF111111);

  /// The pieces of paper that fall over a won game.
  static const paper = [
    Color(0xFFFFD02E),
    Color(0xFFFF5C7A),
    Color(0xFF5CF2A0),
    Color(0xFF6FE3F5),
    white,
  ];

  /// The steps of the podium, and what is written on them. [step] is also
  /// around a white number on a drawing.
  static const gold = Color(0xFFF8B91C);
  static const silver = Color(0xFFD5DCEA);
  static const bronze = Color(0xFFE29A65);
  static const step = Color(0xFF14204A);
}
