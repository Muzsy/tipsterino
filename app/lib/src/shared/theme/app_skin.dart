import 'package:flutter/material.dart';

import 'app_look.dart';
import 'look_palette.dart';

/// The part of a look that [ThemeData] has no place for. Read it with
/// [AppSkin.of].
class AppSkin extends ThemeExtension<AppSkin> {
  const AppSkin({required this.look, required this.palette});

  final AppLook look;
  final LookPalette palette;

  LookStyle get style => look.style;
  BorderRadius get cardRadius => BorderRadius.circular(style.cardRadius);
  BorderRadius get controlRadius => BorderRadius.circular(style.controlRadius);

  static AppSkin of(BuildContext context) =>
      Theme.of(context).extension<AppSkin>() ??
      AppSkin(look: AppLook.initial, palette: AppLook.initial.style.light);

  @override
  AppSkin copyWith({AppLook? look, LookPalette? palette}) =>
      AppSkin(look: look ?? this.look, palette: palette ?? this.palette);

  @override
  AppSkin lerp(AppSkin? other, double t) => t < 0.5 ? this : other ?? this;
}
