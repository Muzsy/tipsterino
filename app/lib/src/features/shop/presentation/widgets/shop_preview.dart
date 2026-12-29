import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/shop.dart';
import 'emoji_picture.dart';
import 'styled_hero_box.dart';
import 'team_crest.dart';

/// Shows an item of the shop the way others will see it.
class ShopPreview extends StatelessWidget {
  const ShopPreview(this.product, {super.key, this.isLarge = false});

  final ShopProduct product;

  /// With the whole of a celebration.
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final height = isLarge ? 140.0 : 88.0;
    switch (product.kind) {
      case ShopItemKind.emoji:
        final emoji = ShopEmoji.values.where((one) => one.pack == product);
        return Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: isLarge ? 12 : 0,
          runSpacing: 12,
          children: [
            for (final one in emoji) EmojiPicture(one, size: isLarge ? 96 : 50),
          ],
        );
      case ShopItemKind.teamCrest:
        return StyledHeroBox(
          child: Center(child: TeamCrest(product, size: isLarge ? 120 : 64)),
        );
      case ShopItemKind.shirt:
        return StyledHeroBox(
          child: Center(child: _Shirt(product, isLarge: isLarge)),
        );
      case ShopItemKind.challengeCard:
        return StyledHeroBox(
          card: product,
          child: _Score(height: height, isLarge: isLarge),
        );
      case ShopItemKind.celebration:
        return StyledHeroBox(
          celebration: product,
          canReplay: isLarge,
          rounds: isLarge ? 1 : 3,
          restAt: isLarge
              ? 1
              : switch (product) {
                  ShopProduct.celebrationConfetti => 0.3,
                  ShopProduct.celebrationFireworks => 0.72,
                  _ => 0.19,
                },
          // Nothing covers a small one.
          child: isLarge
              ? _Score(
                  height: height,
                  isLarge: true,
                  text: loc.challenges_status_won,
                )
              : SizedBox(height: height),
        );
    }
  }
}

/// The big one has the name of the user.
class _Shirt extends ConsumerWidget {
  const _Shirt(this.product, {required this.isLarge});

  final ShopProduct product;
  final bool isLarge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shirt = ReadyShirt.values
        .firstWhere((ready) => ready.code == product.code)
        .shirt;
    return isLarge
        ? ShirtPicture(
            shirt,
            name:
                ref
                    .watch(profileProvider(null))
                    .valueOrNull
                    ?.profile
                    .nickname ??
                '',
            width: 180,
          )
        : ShirtPicture(shirt, width: 116);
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
