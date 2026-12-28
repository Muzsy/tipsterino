import 'package:flutter/material.dart';

/// Colours for the frame around an avatar, given by levels. They stand out on the
/// light and on the dark backgrounds too. The names are what the server knows.
enum FrameColor {
  blue([Color(0xFF2F7FD1)]),
  orange([Color(0xFFE0701A)]),
  purple([Color(0xFF9457D6)]),
  red([Color(0xFFDC3B3B)]),
  teal([Color(0xFF14958A)]),
  pink([Color(0xFFD94A8C)]),
  silver([Color(0xFF8A94A0)]),
  lime([Color(0xFF6B9A1F)]),
  gold([Color(0xFFBF8F0A)]),
  rainbow([
    Color(0xFFDC3B3B),
    Color(0xFFE0701A),
    Color(0xFFBF8F0A),
    Color(0xFF6B9A1F),
    Color(0xFF2F7FD1),
    Color(0xFF9457D6),
    Color(0xFFDC3B3B),
  ]);

  const FrameColor(this.colors);

  /// More than one runs around the frame.
  final List<Color> colors;
}
