import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/in_view.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';
import 'celebration_scene.dart';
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
        final shirt = ReadyShirt.tryParse(product.code)!.shirt;
        return StyledHeroBox(
          child: Center(
            child: isLarge
                ? _OnUser(shirt: shirt)
                : ShirtPicture(shirt, width: 116),
          ),
        );
      case ShopItemKind.hat:
        final hat = Hat.tryParse(product.code)!;
        return StyledHeroBox(
          child: Center(child: isLarge ? _OnUser(hat: hat) : _SmallHat(hat)),
        );
      case ShopItemKind.challengeCard:
        return StyledHeroBox(
          card: product,
          isPlain: !isLarge,
          child: !isLarge && CardColors.of(product)!.picture != null
              // The picture can be seen better without it.
              ? SizedBox(height: height)
              : _Score(height: height, isLarge: isLarge),
        );
      case ShopItemKind.celebration when CelebrationScene.has(product):
        final scene = CelebrationScene(product, isLooping: !isLarge);
        // As high as the other small ones.
        return isLarge
            ? scene
            : InView(
                child: ClipRRect(
                  borderRadius: AppSkin.of(context).cardRadius,
                  child: SizedBox(
                    height: height + 32,
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(width: 320, child: scene),
                    ),
                  ),
                ),
              );
      case ShopItemKind.celebration:
        final box = StyledHeroBox(
          celebration: product,
          isLooping: !isLarge,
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
        return isLarge ? box : InView(child: box);
    }
  }
}

/// The user with something new on, and with everything else that is worn.
class _OnUser extends ConsumerWidget {
  const _OnUser({this.hat, this.shirt});

  /// Null for the one that is worn.
  final Hat? hat;
  final Shirt? shirt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider) ?? '';
    final profile =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        FriendProfile(id: userId, nickname: '');
    final hat = this.hat ?? ref.watch(hatProvider(userId)).valueOrNull;
    final shirt = this.shirt ?? ref.watch(shirtProvider(userId)).valueOrNull;
    return Padding(
      // The place of a hat over the avatar.
      padding: EdgeInsets.only(
        top: hat == null ? 0 : 96 * ProfileAvatar.seatOf(context, profile).over,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 12,
          children: [
            ProfileAvatar.wearing(
              profile: profile,
              look: null,
              hat: hat,
              radius: 48,
            ),
            if (shirt != null)
              ShirtPicture(shirt, name: profile.nickname, width: 150),
          ],
        ),
      ),
    );
  }
}

/// On the avatar of the user, as big as the picture of a shirt.
class _SmallHat extends ConsumerWidget {
  const _SmallHat(this.hat);

  final Hat hat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const height = 116 * 1.07;
    final profile =
        ref.watch(profileProvider(null)).valueOrNull?.profile ??
        const FriendProfile(id: '', nickname: '');
    return SizedBox(
      height: height,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ProfileAvatar.wearing(
          profile: profile,
          look: null,
          hat: hat,
          radius:
              height / 2 / (1 + ProfileAvatar.seatOf(context, profile).over),
        ),
      ),
    );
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
