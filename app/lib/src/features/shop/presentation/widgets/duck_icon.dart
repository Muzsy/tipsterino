import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

/// The sign of the points of the shop: a rubber duck with a scarf, the way the
/// current look draws it.
class DuckIcon extends StatelessWidget {
  const DuckIcon({super.key, this.size = 24});

  /// Its height; it is a little wider.
  final double size;

  static const _aspectRatio = 1.12;

  /// Below this the drawing without the small details is used.
  static const _detailedFrom = 40;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    AppSkin.of(
      context,
    ).look.playAsset(size < _detailedFrom ? 'duck_small' : 'duck'),
    height: size,
    width: size * _aspectRatio,
    excludeFromSemantics: true,
  );
}
