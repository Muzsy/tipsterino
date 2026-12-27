import 'package:flutter/material.dart';

import 'app_look.dart';
import 'app_skin.dart';

/// Turns a look into the theme of the app. The only place where Material
/// components get their style.
class AppTheme {
  AppTheme._();

  static ThemeData of(AppLook look, Brightness brightness) {
    final style = look.style;
    final palette = brightness == Brightness.light ? style.light : style.dark;
    final skin = AppSkin(look: look, palette: palette);
    final text = _textTheme(look, palette.ink);
    final scheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.tint,
      onPrimaryContainer: palette.ink,
      secondary: palette.link,
      onSecondary: palette.ground,
      secondaryContainer: palette.tint,
      onSecondaryContainer: palette.ink,
      tertiary: palette.accent,
      onTertiary: palette.onAccent,
      error: palette.error,
      onError: palette.ground,
      surface: palette.ground,
      onSurface: palette.ink,
      onSurfaceVariant: palette.muted,
      surfaceContainerLowest: palette.ground,
      surfaceContainerLow: palette.card,
      surfaceContainer: palette.card,
      surfaceContainerHigh: palette.card,
      surfaceContainerHighest: palette.raised,
      surfaceTint: Colors.transparent,
      outline: palette.line,
      outlineVariant: palette.cardBorder,
      inverseSurface: palette.ink,
      onInverseSurface: palette.ground,
      inversePrimary: palette.tint,
    );
    final control = RoundedRectangleBorder(borderRadius: skin.controlRadius);
    final cardShape = RoundedRectangleBorder(
      borderRadius: skin.cardRadius,
      side: style.cardBorderWidth == 0
          ? BorderSide.none
          : BorderSide(color: palette.cardBorder, width: style.cardBorderWidth),
    );
    const buttonSize = Size(64, 48);
    final mainButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(buttonSize),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 20),
      ),
      elevation: const WidgetStatePropertyAll(0),
      shape: WidgetStatePropertyAll(control),
      side: style.outlineWidth == 0
          ? null
          : WidgetStatePropertyAll(
              BorderSide(color: palette.line, width: style.outlineWidth),
            ),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? palette.raised
            : palette.primary,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? palette.muted
            : palette.onPrimary,
      ),
    );
    OutlineInputBorder field(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: skin.controlRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.ground,
      fontFamily: style.bodyFont,
      textTheme: text,
      extensions: [skin],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bar,
        foregroundColor: palette.onBar,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          color: palette.onBar,
          fontSize: 26 * style.displayScale,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: cardShape,
      ),
      filledButtonTheme: FilledButtonThemeData(style: mainButton),
      elevatedButtonTheme: ElevatedButtonThemeData(style: mainButton),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          foregroundColor: palette.ink,
          side: BorderSide(color: palette.line, width: 1.5),
          shape: control,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonSize,
          foregroundColor: palette.link,
          shape: control,
          textStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          // Visible on the title bar too.
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? palette.line : null,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          foregroundColor: palette.ink,
          selectedForegroundColor: palette.ground,
          selectedBackgroundColor: palette.ink,
          side: BorderSide(color: palette.line, width: 1.5),
          shape: control,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.card,
        border: field(palette.line),
        enabledBorder: field(palette.line),
        disabledBorder: field(palette.cardBorder),
        focusedBorder: field(palette.link, 2.5),
        errorBorder: field(palette.error),
        focusedErrorBorder: field(palette.error, 2.5),
        labelStyle: TextStyle(color: palette.muted),
        floatingLabelStyle: TextStyle(
          color: palette.ink,
          fontWeight: FontWeight.w600,
        ),
        helperMaxLines: 3,
        errorMaxLines: 3,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.card,
        selectedColor: palette.ink,
        disabledColor: palette.raised,
        side: BorderSide(color: palette.line, width: 1.5),
        shape: control,
        showCheckmark: false,
        labelStyle: text.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.ground
                : palette.ink,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.nav,
        elevation: 0,
        height: 72,
        indicatorColor: palette.navSelected,
        indicatorShape: control,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? palette.onNavSelected
                : palette.onNav,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? palette.ink
                : palette.onNav,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.bar,
        elevation: 0,
        indicatorColor: palette.primary,
        indicatorShape: control,
        selectedIconTheme: IconThemeData(color: palette.onPrimary),
        unselectedIconTheme: IconThemeData(color: palette.onBar),
        selectedLabelTextStyle: text.bodyMedium?.copyWith(
          color: palette.onBar,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: text.bodyMedium?.copyWith(
          color: palette.onBar,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.onBar,
        unselectedLabelColor: palette.onBar,
        indicatorColor: palette.onBar,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.bodyMedium,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.muted,
        textColor: palette.ink,
        selectedColor: palette.link,
        titleTextStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        subtitleTextStyle: text.bodySmall?.copyWith(color: palette.muted),
      ),
      dividerTheme: DividerThemeData(color: palette.cardBorder, thickness: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        shape: RoundedRectangleBorder(borderRadius: skin.cardRadius),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(style.cardRadius),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: palette.ground),
        shape: control,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.link),
    );
  }

  static TextTheme _textTheme(AppLook look, Color ink) {
    final style = look.style;
    TextStyle display(double size, [FontWeight weight = FontWeight.w800]) =>
        TextStyle(
          fontFamily: style.displayFont,
          fontWeight: weight,
          fontSize: size * style.displayScale,
          height: style.displayHeight,
          letterSpacing: 0,
          leadingDistribution: TextLeadingDistribution.even,
          color: ink,
        );
    TextStyle body(double size, [FontWeight weight = FontWeight.w400]) =>
        TextStyle(
          fontFamily: style.bodyFont,
          fontWeight: weight,
          fontSize: size,
          height: 1.4,
          letterSpacing: 0,
          color: ink,
        );
    return TextTheme(
      displayLarge: display(56),
      displayMedium: display(46),
      displaySmall: display(38),
      headlineLarge: display(36),
      headlineMedium: display(34),
      headlineSmall: display(30),
      titleLarge: display(24),
      titleMedium: display(21, FontWeight.w700),
      titleSmall: body(16, FontWeight.w700),
      bodyLarge: body(17),
      bodyMedium: body(16),
      bodySmall: body(14),
      labelLarge: display(19, FontWeight.w700),
      labelMedium: body(13, FontWeight.w600),
      labelSmall: body(13, FontWeight.w600),
    );
  }
}
