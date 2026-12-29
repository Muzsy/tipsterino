import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/cup.dart';

/// The drawing of a trophy, with a name on its plate. The name has to be beside
/// it as text too.
class TrophyPicture extends StatelessWidget {
  const TrophyPicture(
    this.trophy, {
    super.key,
    this.engraving = '',
    this.height = 160,
  });

  /// The size of the drawing, and where the plate is on it.
  static const _size = Size(200, 225);
  static const _plate = Rect.fromLTWH(66, 186, 68, 19);

  final CupTrophy trophy;
  final String engraving;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: _size,
          child: Stack(
            children: [
              SvgPicture.asset(
                'assets/trophies/${trophy.name}.svg',
                width: _size.width,
                height: _size.height,
              ),
              if (engraving.isNotEmpty)
                Positioned.fromRect(
                  rect: _plate,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      engraving,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        color: _engraved,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  /// The plate has the same colour in every look, so what is on it too.
  static const _engraved = Color(0xFF5A3200);
}
