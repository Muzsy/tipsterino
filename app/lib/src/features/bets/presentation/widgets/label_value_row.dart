import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

class LabelValueRow extends StatelessWidget {
  const LabelValueRow(
    this.label,
    this.value, {
    super.key,
    this.isStrong = false,
    this.isFigure = false,
  });

  final String label;
  final String value;
  final bool isStrong;

  /// The big number of a [HeroBox].
  final bool isFigure;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      // The value gets its own line where both do not fit.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          children: [
            Text(label),
            Text(
              value,
              style: isFigure
                  ? textTheme.headlineSmall?.copyWith(
                      color: AppSkin.of(context).palette.heroFigure,
                    )
                  : isStrong
                  ? textTheme.titleMedium
                  : textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
