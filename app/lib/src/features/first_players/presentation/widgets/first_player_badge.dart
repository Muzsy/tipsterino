import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

/// The badge of the first players. A small one has a simpler drawing.
class FirstPlayerBadge extends StatelessWidget {
  const FirstPlayerBadge({super.key, this.height = 44});

  final double height;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Tooltip(
      message: '${loc.og_name}. ${loc.og_badge_hint}',
      triggerMode: TooltipTriggerMode.tap,
      child: SvgPicture.asset(
        AppSkin.of(
          context,
        ).look.playAsset(height < 70 ? 'og_badge_small' : 'og_badge'),
        height: height,
        excludeFromSemantics: true,
      ),
    );
  }
}
