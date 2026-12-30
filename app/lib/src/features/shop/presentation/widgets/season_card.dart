import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';
import '../shop_labels.dart';
import 'duck_in_hat.dart';

/// The collection that is sold now: its picture, its last day and its [items].
class SeasonCard extends StatelessWidget {
  const SeasonCard(this.current, {super.key, required this.items});

  final SeasonDay current;

  /// The tiles.
  final Widget items;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = CardColors.of(current.season.card)!;
    final color = colors.onBack;
    final back = colors.back.first;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: back,
        borderRadius: skin.cardRadius,
        border: skin.style.outlineWidth == 0
            ? null
            : Border.all(
                color: skin.palette.line,
                width: skin.style.outlineWidth,
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Positioned.fill(
                // Less than the shade over it, or its edge would be a line.
                bottom: 1,
                child: Image.asset(
                  'assets/shop/cards/${colors.picture}.webp',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  gaplessPlayback: true,
                ),
              ),
              DecoratedBox(
                // The text is on the lower half.
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.4, 0.75, 1],
                    colors: [
                      back.withValues(alpha: 0),
                      back.withValues(alpha: 0.85),
                      back,
                    ],
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 200,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 120, 12, 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            loc.shopSeason(current.season),
                            style: textTheme.headlineSmall?.copyWith(
                              color: color,
                            ),
                          ),
                        ),
                        Text(
                          loc.shopUntil(current.day),
                          style: textTheme.titleSmall?.copyWith(color: color),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 8), child: items),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Text(
              loc.shop_season_again,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// What comes next, between two collections.
class NextSeasonCard extends StatelessWidget {
  const NextSeasonCard(this.next, {super.key});

  final SeasonDay next;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 16,
          children: [
            DuckInHat(next.season.hat, size: 52),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      loc.shopSeason(next.season),
                      style: textTheme.titleLarge,
                    ),
                  ),
                  Text(loc.shop_season_next(loc.shopDay(next.day))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
