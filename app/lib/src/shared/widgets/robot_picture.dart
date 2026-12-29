import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_skin.dart';

/// The machine the user plays against, the way the current look draws it. Its
/// name has to be beside it as text.
class RobotPicture extends StatelessWidget {
  const RobotPicture({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    AppSkin.of(context).look.playAsset('robot'),
    height: height,
    excludeFromSemantics: true,
  );
}
