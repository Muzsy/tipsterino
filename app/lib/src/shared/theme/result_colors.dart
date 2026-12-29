import 'package:flutter/painting.dart';

/// How a game ended, the same in every look. White text can be read on all of
/// them. The colour is never the only sign.
abstract final class ResultColors {
  static const won = Color(0xFF17683A);
  static const draw = Color(0xFF5B6478);
  static const lost = Color(0xFFB3261E);
  static const text = Color(0xFFFFFFFF);
}
