import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/badges/presentation/state/badges_providers.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badges_card.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/presentation/shop_labels.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';

import '../../domain/outfit.dart';
import 'hanger.dart';
import 'paint_pot.dart';
import 'shelf_item.dart';

typedef OnWear = ValueChanged<Outfit>;

/// Rows of equally wide things, fewer in a row with large text.
class _Row extends StatefulWidget {
  const _Row({
    required this.columns,
    this.spacing = 20,
    this.inSteps = false,
    required this.children,
  });

  final int columns;

  /// Between the rows.
  final double spacing;

  /// Whether a row comes in with each frame. All the pictures at once would hold up
  /// the page while it opens.
  final bool inSteps;
  final List<Widget> children;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  /// Null when all of them are.
  late int? _shownRows = widget.inSteps ? 0 : null;

  @override
  void initState() {
    super.initState();
    if (widget.inSteps) _showMore();
  }

  void _showMore() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final rows = _shownRows! + 1;
    final isLast = rows * widget.columns >= widget.children.length;
    setState(() => _shownRows = isLast ? null : rows);
    if (!isLast) _showMore();
  });

  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.textScalerOf(context).scale(10) > 14
        ? math.max(1, widget.columns - 1)
        : widget.columns;
    final children = switch (_shownRows) {
      final rows? => widget.children.take(rows * columns).toList(),
      null => widget.children,
    };
    return Column(
      spacing: widget.spacing,
      children: [
        for (var i = 0; i < children.length; i += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (var j = i; j < i + columns; j++)
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

void _tellLevel(BuildContext context, int level) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.room_locked(level))),
    );
}

double _tilt(BuildContext context, int index) {
  final tilts = RoomStyle.of(context).tileTilts;
  return tilts[index % tilts.length];
}

/// The rewards of a kind that the user has, and a few that come next.
List<T> _withNext<T extends LevelReward>(
  LevelRewards rewards, {
  int atLeast = 3,
}) {
  final reached = rewards.reached<T>().toList();
  final locked = rewards.rewards.whereType<T>().where(
    (reward) => reward.level > rewards.level,
  );
  return [...reached, ...locked.take(math.max(1, atLeast - reached.length))];
}

class AvatarShelf extends StatelessWidget {
  const AvatarShelf({
    super.key,
    required this.wardrobe,
    required this.outfit,
    required this.onWear,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;
  final OnWear onWear;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final shown = ProfileAvatar.shownKey(outfit.avatarKey);
    final keys = [
      ...ProfileAvatar.drawnKeys,
      for (final gift in wardrobe.gifts) gift.code,
      ProfileAvatar.monogramKey,
    ];
    final hats = wardrobe.hats?.owned ?? const <Hat>[];
    final avatars = _Row(
      columns: 4,
      inSteps: true,
      children: [
        for (final (i, key) in keys.indexed)
          ShelfItem(
            key: ValueKey('avatar_$key'),
            label: loc.avatarName(skin.look, key),
            isLabelShown: false,
            isChosen: key == shown,
            note: Gift.avatarOf(key) == null ? null : loc.room_gift,
            tilt: _tilt(context, i),
            onTap: () => onWear(outfit.withAvatar(key)),
            picture: FittedBox(
              child: switch (Gift.avatarOf(key)) {
                final gift? => GiftThumbnail(gift, width: 64),
                null => ProfileAvatar.wearing(
                  look: null,
                  radius: 32,
                  profile: FriendProfile(
                    id: '',
                    nickname: wardrobe.profile.nickname,
                    avatarKey: key,
                  ),
                ),
              },
            ),
          ),
      ],
    );
    if (hats.isEmpty) return avatars;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        avatars,
        Text(
          loc.room_hats,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: RoomStyle.of(context).onShelf,
          ),
        ),
        _Row(
          columns: 3,
          children: [
            for (final (i, hat) in [...hats, null].indexed)
              ShelfItem(
                key: ValueKey(hat?.code ?? 'hat_none'),
                label: hat == null
                    ? loc.room_hat_none
                    : loc.shopProduct(ShopProduct.tryParse(hat.code)!),
                isChosen: hat == outfit.hat,
                tilt: hat == null ? 0 : _tilt(context, i),
                onTap: () => onWear(outfit.withHat(hat)),
                picture: Padding(
                  // The place of a hat over the avatar.
                  padding: const EdgeInsets.only(top: 30),
                  child: ProfileAvatar.wearing(
                    look: null,
                    hat: hat,
                    radius: 29,
                    profile: FriendProfile(
                      id: '',
                      nickname: wardrobe.profile.nickname,
                      avatarKey: outfit.avatarKey,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class ShirtShelf extends ConsumerWidget {
  const ShirtShelf({
    super.key,
    required this.wardrobe,
    required this.outfit,
    required this.onWear,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;
  final OnWear onWear;

  static const _width = 88.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final room = RoomStyle.of(context);
    final skin = AppSkin.of(context);
    final shirts = wardrobe.shirts!;
    final hasDesign = shirts.shirt != null;
    // Without the right to design, the designer only offers to become a member.
    final canOpenDesigner = shirts.canDesign || ref.watch(canJoinProvider);
    final hasShop = ref.watch(shopEnabledProvider);
    Widget sign(IconData icon) => CircleAvatar(
      radius: 29,
      backgroundColor: skin.palette.accent,
      foregroundColor: skin.palette.onAccent,
      child: Icon(icon, size: 32),
    );
    return _Row(
      columns: 3,
      inSteps: true,
      children: [
        for (final (i, code) in wardrobe.shirtCodes.indexed)
          ShelfItem(
            key: ValueKey('shirt_$code'),
            label: code == ownShirtCode
                ? loc.room_shirt_own
                : loc.shopProduct(ShopProduct.tryParse(code)!),
            isChosen: code == outfit.shirt,
            tilt: _tilt(context, i),
            onTap: () => onWear(outfit.withShirt(code)),
            picture: FittedBox(
              child: ShirtPicture(
                wardrobe.shirtOf(code)!,
                name: wardrobe.profile.nickname,
                width: _width,
              ),
            ),
          ),
        ShelfItem(
          key: const ValueKey('shirt_none'),
          label: loc.room_shirt_none,
          isChosen: outfit.shirt == null,
          onTap: () => onWear(outfit.withShirt(null)),
          picture: FittedBox(
            child: Builder(
              builder: (context) => Hanger(
                color: outfit.shirt == null
                    ? IconTheme.of(context).color!
                    : room.shelfHanger,
                strokeWidth: room.hangerWidth * 1.4,
                isBoxy: skin.look == AppLook.arcade,
                width: _width,
              ),
            ),
          ),
        ),
        if (canOpenDesigner)
          ShelfItem(
            key: const ValueKey('shirt_designer'),
            label: hasDesign ? loc.shirt_change : loc.shirt_design,
            onTap: () => context.pushNamed('shirt'),
            picture: hasDesign
                ? sign(Icons.brush)
                : const FittedBox(
                    child: ShirtPicture(
                      Shirt.initial,
                      width: _width,
                      isBlank: true,
                    ),
                  ),
          ),
        if (hasShop)
          ShelfItem(
            key: const ValueKey('shirt_shop'),
            label: loc.shop_title,
            onTap: () => context.pushNamed('shop'),
            picture: SvgPicture.asset(
              'assets/play/shop.svg',
              height: 62,
              excludeFromSemantics: true,
            ),
          ),
      ],
    );
  }
}

class BadgeShelf extends ConsumerWidget {
  const BadgeShelf({
    super.key,
    required this.wardrobe,
    required this.outfit,
    required this.slot,
    required this.onWear,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;

  /// Where the next one goes.
  final int slot;
  final OnWear onWear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final rewards = wardrobe.rewards!;
    final look = outfit.look!;
    final worn = look.badges;
    final hint = Text(
      rewards.badges.isEmpty
          ? loc.room_badges_empty
          : rewards.pins == 0
          ? loc.room_locked(_firstPin(rewards))
          : slot == 0
          ? loc.room_badge_first
          : loc.room_badge_other,
      textAlign: TextAlign.center,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(color: RoomStyle.of(context).onShelf),
    );
    void pin(BadgeCode badge) {
      if (rewards.pins == 0) return _tellLevel(context, _firstPin(rewards));
      onWear(
        outfit.withLook((
          frame: look.frame,
          title: look.title,
          color: look.color,
          badges: pinBadge(worn, badge, slot),
        )),
      );
    }

    return Column(
      spacing: 16,
      children: [
        hint,
        _Row(
          columns: 3,
          children: [
            for (final (i, badge) in rewards.badges.indexed)
              ShelfItem(
                key: ValueKey('badge_${badge.value}'),
                label: loc.badgeName(badge),
                isChosen: worn.contains(badge),
                note: switch (worn.indexOf(badge)) {
                  < 0 => null,
                  0 => loc.room_badge_on_avatar,
                  _ => loc.room_badge_under_name,
                },
                tilt: _tilt(context, i),
                onTap: () => pin(badge),
                picture: BadgePicture(badge, radius: 30),
              ),
            // What can be earned, while there is nothing else to see.
            if (rewards.badges.isEmpty)
              for (final badge
                  in (ref.watch(badgesProvider(null)).valueOrNull ??
                          const <UserBadge>[])
                      .take(6))
                ShelfItem(
                  label: loc.badgeName(badge.code),
                  isPale: true,
                  onTap: () => ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          loc.badgeDescription(badge.code, badge.threshold),
                        ),
                      ),
                    ),
                  picture: BadgePicture(
                    badge.code,
                    radius: 30,
                    isEarned: false,
                  ),
                ),
          ],
        ),
      ],
    );
  }

  static int _firstPin(LevelRewards rewards) =>
      rewards.rewards.whereType<PinReward>().first.level;
}

class FrameShelf extends StatelessWidget {
  const FrameShelf({
    super.key,
    required this.wardrobe,
    required this.outfit,
    required this.onWear,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;
  final OnWear onWear;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final rewards = wardrobe.rewards!;
    final look = outfit.look!;
    final worn = rewards.wear(look).frame;
    void wear(FrameChoice frame, FrameColor? color) => onWear(
      outfit.withLook((
        frame: frame,
        title: look.title,
        color: color,
        badges: look.badges,
      )),
    );
    Widget avatar(LevelLook? look) => FittedBox(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: skin.palette.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: ProfileAvatar.wearing(
            radius: 38,
            look: look,
            profile: FriendProfile(
              id: '',
              nickname: wardrobe.profile.nickname,
              avatarKey: outfit.avatarKey,
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        _Row(
          columns: 3,
          children: [
            ShelfItem(
              key: const ValueKey('frame_none'),
              label: loc.look_none,
              isChosen: worn == null,
              onTap: () => wear(const FrameChoice.none(), look.color),
              picture: avatar(null),
            ),
            for (final (i, reward) in _withNext<FrameReward>(rewards).indexed)
              if (reward.level <= rewards.level)
                ShelfItem(
                  key: ValueKey('frame_${reward.frame.value}'),
                  label: loc.frameTitle(reward.frame),
                  isChosen: worn == reward.frame,
                  tilt: _tilt(context, i),
                  onTap: () =>
                      wear(wardrobe.frameChoice(reward.frame), look.color),
                  picture: avatar(
                    rewards.wear((
                      frame: wardrobe.frameChoice(reward.frame),
                      title: look.title,
                      color: look.color,
                      badges: const [],
                    )),
                  ),
                )
              else
                ShelfItem(
                  label: loc.frameTitle(reward.frame),
                  isPale: true,
                  note: loc.tasks_level(reward.level),
                  noteIcon: Icons.lock,
                  onTap: () => _tellLevel(context, reward.level),
                  picture: avatar(
                    LevelLook(frame: reward.frame, color: look.color),
                  ),
                ),
          ],
        ),
        if (rewards.rewards.any((reward) => reward is ColorReward))
          Semantics(
            container: true,
            label: loc.look_color,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                _Pot(
                  key: const ValueKey('color_page'),
                  colors: [skin.palette.primary],
                  label: loc.look_color_page,
                  isChosen: look.color == null,
                  onTap: () => wear(look.frame, null),
                ),
                for (final reward in _withNext<ColorReward>(
                  rewards,
                  atLeast: 5,
                ))
                  _Pot(
                    key: ValueKey('color_${reward.color.name}'),
                    colors: reward.color.colors,
                    label: loc.frameColor(reward.color),
                    isLocked: reward.level > rewards.level,
                    isChosen: look.color == reward.color,
                    onTap: () => reward.level > rewards.level
                        ? _tellLevel(context, reward.level)
                        : wear(look.frame, reward.color),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Pot extends StatelessWidget {
  const _Pot({
    super.key,
    required this.colors,
    required this.label,
    this.isLocked = false,
    required this.isChosen,
    required this.onTap,
  });

  final List<Color> colors;
  final String label;
  final bool isLocked;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    final radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: isChosen,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: isChosen ? room.chosenPot : Colors.transparent,
                  width: 3,
                ),
              ),
              child: Stack(
                children: [
                  PaintPot(colors, width: 40),
                  if (isLocked)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: room.tag,
                        foregroundColor: room.onTag,
                        child: const Icon(Icons.lock, size: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TitleShelf extends StatelessWidget {
  const TitleShelf({
    super.key,
    required this.wardrobe,
    required this.outfit,
    required this.onWear,
  });

  final Wardrobe wardrobe;
  final Outfit outfit;
  final OnWear onWear;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final rewards = wardrobe.rewards!;
    final look = outfit.look!;
    LookChoice wearing(FrameChoice title) => (
      frame: look.frame,
      title: title,
      color: look.color,
      badges: look.badges,
    );
    final worn = rewards.wear(look).title;
    return _Row(
      columns: 2,
      spacing: 24,
      children: [
        ShelfItem(
          key: const ValueKey('title_none'),
          isPlaque: true,
          label: loc.room_title_none,
          isChosen: worn == null,
          onTap: () =>
              onWear(outfit.withLook(wearing(const FrameChoice.none()))),
          picture: _TitleText(loc.room_title_none),
        ),
        for (final reward in _withNext<FrameReward>(rewards))
          if (reward.level <= rewards.level)
            _own(
              loc,
              reward.frame,
              wearing(wardrobe.frameChoice(reward.frame)),
              isChosen: worn == reward.frame,
            )
          else
            ShelfItem(
              isPlaque: true,
              label: loc.frameTitle(reward.frame),
              isPale: true,
              note: loc.tasks_level(reward.level),
              noteIcon: Icons.lock,
              onTap: () => _tellLevel(context, reward.level),
              picture: _TitleText(loc.frameTitle(reward.frame)),
            ),
      ],
    );
  }

  Widget _own(
    AppLocalizations loc,
    LevelFrameKind title,
    LookChoice choice, {
    required bool isChosen,
  }) {
    // The highest one has a number after a while.
    final label = loc.lookTitle(wardrobe.rewards!.wear(choice))!;
    return ShelfItem(
      key: ValueKey('title_${title.value}'),
      isPlaque: true,
      label: label,
      isChosen: isChosen,
      onTap: () => onWear(outfit.withLook(choice)),
      picture: _TitleText(label),
    );
  }
}

class _TitleText extends StatelessWidget {
  const _TitleText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(color: IconTheme.of(context).color),
    ),
  );
}
