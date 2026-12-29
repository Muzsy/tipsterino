import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/gift.dart';

/// The badge of a member. A tap tells the grade and the months.
class ClubBadge extends StatelessWidget {
  const ClubBadge(this.months, {super.key, this.height = 38});

  final int months;
  final double height;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final grade = ClubGrade.of(months);
    return Tooltip(
      message:
          '${loc.gifts_club_grade(grade.name)}, ${loc.gifts_club_months(months)}',
      triggerMode: TooltipTriggerMode.tap,
      child: SvgPicture.asset(
        'assets/gifts/club_${grade.name}.svg',
        height: height,
        excludeFromSemantics: true,
      ),
    );
  }
}
