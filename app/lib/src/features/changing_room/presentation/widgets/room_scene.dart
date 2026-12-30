import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/presentation/shop_labels.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';

import '../../domain/outfit.dart';
import 'hanger.dart';
import 'put_on.dart';

/// The shelves, in the order of their tabs.
enum Shelf { avatar, shirt, badge, frame, title }

/// The room of the look with everything that the user has on. A tap on a thing
/// opens its shelf.
class RoomScene extends StatelessWidget {
  const RoomScene({
    super.key,
    required this.wardrobe,
    required this.outfit,
    required this.shelves,
    required this.badgeSlot,
    required this.onShelf,
    required this.onBadgeSlot,
    required this.onShuffle,
    required this.onUndo,
    required this.onGifts,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;

  /// Those that there are.
  final List<Shelf> shelves;

  /// The place for the next badge. Null while another shelf is open.
  final int? badgeSlot;
  final ValueChanged<Shelf> onShelf;
  final ValueChanged<int> onBadgeSlot;
  final VoidCallback onShuffle;

  /// Null when there is nothing to bring back.
  final VoidCallback? onUndo;

  /// Null while there are no gifts.
  final VoidCallback? onGifts;

  static const size = Size(390, 330);
  static const _shirtWidth = 140.0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final room = RoomStyle.of(context);
    final nickname = wardrobe.profile.nickname;
    final shirt = wardrobe.shirtOf(outfit.shirt);
    final look = switch ((wardrobe.rewards, outfit.look)) {
      (final rewards?, final choice?) => rewards.wear(choice),
      _ => null,
    };
    final title = loc.lookTitle(look);
    return ClipRect(
      child: FittedBox(
        child: SizedBox.fromSize(
          size: size,
          // The scene grows with the window, so its text needs less of it.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  // Until the image is there.
                  child: ColoredBox(color: skin.style.friendScene.ground),
                ),
                Positioned.fill(
                  child: Image.asset(
                    skin.look.roomAsset,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                  ),
                ),
                if (shelves.contains(Shelf.shirt))
                  Positioned(
                    left: 208,
                    top: 28,
                    width: _shirtWidth,
                    child: _Zone(
                      key: const ValueKey('room_shirt'),
                      label: loc.room_shirt,
                      value: _shirtName(loc, shirt),
                      onTap: () => onShelf(Shelf.shirt),
                      child: PutOn(
                        worn: outfit.shirt,
                        swings: true,
                        child: SizedBox(
                          height: 190,
                          child: Stack(
                            children: [
                              Hanger(
                                color: room.hanger,
                                strokeWidth: room.hangerWidth,
                                isBoxy: skin.look == AppLook.arcade,
                                width: _shirtWidth,
                              ),
                              if (shirt != null)
                                Positioned(
                                  top: 29,
                                  child: ShirtPicture(
                                    shirt,
                                    name: nickname,
                                    width: _shirtWidth,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 44,
                  top: 54,
                  child: _Zone(
                    key: const ValueKey('room_avatar'),
                    label: loc.look_avatar,
                    value: loc.avatarName(
                      skin.look,
                      ProfileAvatar.shownKey(outfit.avatarKey),
                    ),
                    onTap: () => onShelf(Shelf.avatar),
                    child: PutOn(
                      worn: (
                        outfit.avatarKey,
                        outfit.hat,
                        look?.frame,
                        look?.color,
                        look?.badges.firstOrNull,
                      ),
                      child: _RoomAvatar(
                        profile: FriendProfile(
                          id: wardrobe.profile.id,
                          nickname: nickname,
                          avatarKey: outfit.avatarKey,
                        ),
                        look: look,
                        hat: outfit.hat,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 60,
                  right: 60,
                  top: 220,
                  child: Center(
                    child: _Zone(
                      key: const ValueKey('room_title'),
                      label: title == null ? nickname : '$nickname, $title',
                      onTap: shelves.contains(Shelf.title)
                          ? () => onShelf(Shelf.title)
                          : null,
                      child: PutOn(
                        worn: title,
                        child: _Plate(nickname: nickname, title: title),
                      ),
                    ),
                  ),
                ),
                if (shelves.contains(Shelf.badge))
                  Positioned(
                    left: 100,
                    right: 100,
                    bottom: 4,
                    child: Center(child: _slots(context, loc)),
                  ),
                Positioned(
                  left: 4,
                  bottom: 4,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Dice(label: loc.room_mix, onTap: onShuffle),
                      if (onUndo != null)
                        IconButton(
                          key: const ValueKey('room_undo'),
                          tooltip: loc.room_undo,
                          onPressed: onUndo,
                          color: SceneInk.white,
                          icon: const Icon(
                            Icons.undo,
                            size: 28,
                            shadows: _textShadow,
                          ),
                        ),
                    ],
                  ),
                ),
                if (onGifts != null)
                  Positioned(
                    right: 10,
                    bottom: 5,
                    child: Tooltip(
                      message: loc.gifts_title,
                      excludeFromSemantics: true,
                      child: _Zone(
                        label: loc.gifts_title,
                        onTap: onGifts,
                        child: SvgPicture.asset(
                          skin.look.playAsset('gift'),
                          width: 54,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _shirtName(AppLocalizations loc, Shirt? shirt) => shirt == null
      ? loc.room_shirt_none
      : outfit.shirt == ownShirtCode
      ? loc.room_shirt_own
      : loc.shopProduct(ShopProduct.tryParse(outfit.shirt)!);

  Widget _slots(BuildContext context, AppLocalizations loc) {
    final badges = outfit.look?.badges ?? const [];
    final rewards = wardrobe.rewards!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final reward in rewards.rewards.whereType<PinReward>())
          _BadgeSlot(
            key: ValueKey('room_badge_${reward.count - 1}'),
            label: loc.room_badge_place(reward.count),
            badge: badges.elementAtOrNull(reward.count - 1),
            isLocked: reward.level > rewards.level,
            isChosen: badgeSlot == reward.count - 1,
            onTap: () => onBadgeSlot(reward.count - 1),
          ),
      ],
    );
  }
}

const _textShadow = [
  Shadow(color: SceneInk.shadow, offset: Offset(0, 1), blurRadius: 3),
];

/// A part of the scene that can be tapped.
class _Zone extends StatelessWidget {
  const _Zone({
    super.key,
    required this.label,
    this.value,
    required this.onTap,
    required this.child,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    value: value,
    excludeSemantics: true,
    onTap: onTap,
    child: MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    ),
  );
}

class _RoomAvatar extends StatelessWidget {
  const _RoomAvatar({
    required this.profile,
    required this.look,
    required this.hat,
  });

  final FriendProfile profile;
  final LevelLook? look;
  final Hat? hat;

  static const _radius = 68.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      // A frame may have the colour of the room.
      color: AppSkin.of(context).palette.card,
    ),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: ProfileAvatar.wearing(
        profile: profile,
        look: look,
        hat: hat,
        radius: _radius,
      ),
    ),
  );
}

class _Plate extends StatelessWidget {
  const _Plate({required this.nickname, required this.title});

  final String nickname;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    final textTheme = Theme.of(context).textTheme;
    final title = this.title;
    return Transform.rotate(
      angle: room.plateTilt,
      child: Container(
        constraints: const BoxConstraints(minWidth: 176, maxHeight: 54),
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 4),
        decoration: room.plate,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                nickname,
                style: textTheme.titleLarge?.copyWith(
                  color: room.onPlate,
                  height: 1.1,
                ),
              ),
              if (title != null)
                Text(
                  title,
                  style: textTheme.labelLarge?.copyWith(
                    color: room.onPlate,
                    height: 1.2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeSlot extends StatelessWidget {
  const _BadgeSlot({
    super.key,
    required this.label,
    required this.badge,
    required this.isLocked,
    required this.isChosen,
    required this.onTap,
  });

  final String label;
  final BadgeCode? badge;
  final bool isLocked;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final badge = this.badge;
    return _Zone(
      label: label,
      value: badge == null ? null : loc.badgeName(badge),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: isChosen && !isLocked
              ? Border.all(color: SceneInk.chosen, width: 2.5)
              : null,
        ),
        child: badge != null
            ? Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: SceneInk.white,
                ),
                child: BadgePicture(badge, radius: 17),
              )
            : Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SceneInk.shadow,
                  border: Border.all(color: SceneInk.white, width: 2),
                ),
                child: Icon(
                  isLocked ? Icons.lock_outline : Icons.add,
                  size: 20,
                  color: SceneInk.white,
                ),
              ),
      ),
    );
  }
}

class _Dice extends StatelessWidget {
  const _Dice({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Zone(
    key: const ValueKey('room_dice'),
    label: label,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 56),
      child: Column(
        children: [
          SvgPicture.asset(
            AppSkin.of(context).look.diceAsset,
            width: 40,
            excludeFromSemantics: true,
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: SceneInk.white,
              height: 1.1,
              shadows: _textShadow,
            ),
          ),
        ],
      ),
    ),
  );
}
