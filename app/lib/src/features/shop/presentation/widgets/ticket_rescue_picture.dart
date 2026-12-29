import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/coin_icon.dart';

import 'styled_hero_box.dart';

/// A ticket with one wrong tip, and the coins that come back after the review.
class TicketRescuePicture extends StatelessWidget {
  const TicketRescuePicture({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: StyledHeroBox(
      child: Builder(
        builder: (context) {
          final palette = AppSkin.of(context).palette;
          final style = Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: palette.hero,
            fontWeight: FontWeight.w800,
          );
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                const _Ticket(),
                Icon(Icons.arrow_forward, color: palette.onHero),
                // The screen the referee looks at.
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.onHero,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.rescue_title,
                      style: style,
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward, color: palette.onHero),
                const CoinIcon(size: 56),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _Ticket extends StatelessWidget {
  const _Ticket();

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          children: [
            for (final isRight in [true, true, false])
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Container(
                    width: 28,
                    height: 5,
                    color: palette.muted.withValues(alpha: 0.6),
                  ),
                  Icon(
                    isRight ? Icons.check : Icons.close,
                    size: 20,
                    color: isRight ? palette.success : palette.error,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
