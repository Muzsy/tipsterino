import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/shirt.dart';
import '../shirt_colors.dart';
import '../shirt_drawing.dart';

/// A shirt from behind. A small one has the number only, a big one the name too.
class ShirtPicture extends StatelessWidget {
  const ShirtPicture(
    this.shirt, {
    super.key,
    this.name = '',
    this.width = 34,
    this.isBlank = false,
  });

  final Shirt shirt;

  /// The nickname. It has to be beside the picture as text too.
  final String name;
  final double width;

  /// Without anything written on it. For choosing a pattern.
  final bool isBlank;

  static const _font = 'Baloo 2';

  @override
  Widget build(BuildContext context) {
    final isBig = width > 70;
    final isOg = shirt.pattern == ShirtPattern.og;
    final (:ink, :halo) = shirtInk(shirt);

    Widget print(Rect area, String text, double size, double stroke) =>
        Positioned.fromRect(
          rect: area,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Stack(
              children: [
                for (final isHalo in [true, false])
                  Text(
                    text,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: _font,
                      fontWeight: FontWeight.w800,
                      fontSize: size,
                      height: 1,
                      letterSpacing: 0,
                      color: isHalo ? null : ink,
                      foreground: isHalo
                          ? (Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = stroke
                              ..strokeJoin = StrokeJoin.round
                              ..color = halo)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        );

    final picture = SizedBox(
      width: width,
      height: width * shirtDrawingSize.height / shirtDrawingSize.width,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: shirtDrawingSize,
          child: Stack(
            children: [
              Positioned.fill(
                // A browser draws the whole page again in each frame of a scroll,
                // and the ready shirts have too many details for that.
                child: shirt.pattern.isReadyMade
                    ? Image.asset(
                        'assets/shirts/${shirt.pattern.name}${isBig ? '' : '_small'}.webp',
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                        gaplessPlayback: true,
                      )
                    : SvgPicture.string(shirtSvg(shirt, isDetailed: isBig)),
              ),
              if (!isBlank && isBig && name.isNotEmpty)
                print(
                  const Rect.fromLTWH(54, 42, 92, 28),
                  name.toUpperCase(),
                  22,
                  5,
                ),
              // OG is a part of the drawing.
              if (!isBlank && !isOg)
                print(
                  isBig
                      ? const Rect.fromLTWH(52, 72, 96, 90)
                      : const Rect.fromLTWH(48, 56, 104, 120),
                  '${shirt.number}',
                  isBig ? 84 : 100,
                  isBig ? 9 : 12,
                ),
            ],
          ),
        ),
      ),
    );
    return isBlank
        ? ExcludeSemantics(child: picture)
        : Semantics(
            label: isOg
                ? AppLocalizations.of(context)!.og_name
                : AppLocalizations.of(context)!.shirt_number(shirt.number),
            excludeSemantics: true,
            child: picture,
          );
  }
}
