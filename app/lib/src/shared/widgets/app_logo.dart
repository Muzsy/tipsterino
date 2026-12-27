import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The logo of the app: the winking ball and, unless [isIconOnly], the name
/// beside it. It is the same in every look, only the colour of the name follows
/// what is behind it.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.height = 40,
    required this.color,
    this.isIconOnly = false,
  });

  final double height;

  /// Colour of the name, the text colour of the surface below it.
  final Color color;
  final bool isIconOnly;

  @override
  Widget build(BuildContext context) {
    // On a dark surface the dots of the name are yellow, like the icon.
    final isOnDark =
        ThemeData.estimateBrightnessForColor(color) == Brightness.light;
    return Semantics(
      label: 'Tipsterino',
      image: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: height * 0.24,
        children: [
          SvgPicture.asset(
            'assets/brand/icon.svg',
            height: height,
            width: height,
            excludeFromSemantics: true,
          ),
          if (!isIconOnly)
            Flexible(
              child: SvgPicture.asset(
                isOnDark
                    ? 'assets/brand/wordmark_on_dark.svg'
                    : 'assets/brand/wordmark.svg',
                height: height * 0.62,
                theme: SvgTheme(currentColor: color),
                excludeFromSemantics: true,
              ),
            ),
        ],
      ),
    );
  }
}
