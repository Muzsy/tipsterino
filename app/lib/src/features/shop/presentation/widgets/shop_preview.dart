import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import 'phrase_bubble.dart';
import 'styled_hero_box.dart';
import 'team_crest.dart';

/// Shows an item of the shop the way others will see it.
class ShopPreview extends StatelessWidget {
  const ShopPreview(this.product, {super.key, this.isLarge = false});

  final ShopProduct product;

  /// With every sentence of a pack, and the whole of a celebration.
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final height = isLarge ? 140.0 : 88.0;
    switch (product.kind) {
      case ShopItemKind.phrases:
        final phrases = ChallengePhrase.values.where(
          (phrase) => phrase.pack == product,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            for (final (i, phrase)
                in phrases.take(isLarge ? phrases.length : 2).indexed)
              PhraseBubble(loc.challengePhrase(phrase), isMine: i.isOdd),
          ],
        );
      case ShopItemKind.teamCrest:
        return StyledHeroBox(
          child: Center(child: TeamCrest(product, size: isLarge ? 120 : 64)),
        );
      case ShopItemKind.challengeCard:
        return StyledHeroBox(
          card: product,
          child: _Score(height: height, isLarge: isLarge),
        );
      case ShopItemKind.celebration:
        return StyledHeroBox(
          celebration: product,
          restAt: isLarge
              ? 1
              : product == ShopProduct.celebrationFireworks
              ? 0.5
              : 0.75,
          child: _Score(
            height: height,
            isLarge: isLarge,
            text: loc.challenges_status_won,
          ),
        );
    }
  }
}

/// Stands for the score of a challenge.
class _Score extends StatelessWidget {
  const _Score({required this.height, required this.isLarge, this.text});

  final double height;
  final bool isLarge;
  final String? text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: Builder(
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '3 – 1',
              style:
                  (isLarge ? textTheme.displaySmall : textTheme.headlineSmall)
                      ?.copyWith(
                        color: AppSkin.of(context).palette.heroFigure,
                        fontWeight: FontWeight.w700,
                      ),
            ),
            if (text case final text?)
              Text(
                text,
                textAlign: TextAlign.center,
                style: textTheme.titleSmall,
              ),
          ],
        );
      },
    ),
  );
}
