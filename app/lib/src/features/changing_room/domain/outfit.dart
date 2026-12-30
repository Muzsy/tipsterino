import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/gifts/domain/gift.dart';
import 'package:tipsterino/src/features/hats/domain/hat.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/shirts/domain/shirt.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';

/// Everything that a user wears at once.
@immutable
class Outfit {
  const Outfit({
    required this.avatarKey,
    required this.shirt,
    this.hat,
    required this.look,
  });

  /// Null for a user who has not chosen one.
  final String? avatarKey;

  /// [ownShirtCode], the code of a [ReadyShirt], or null for none.
  final String? shirt;

  final Hat? hat;

  /// Null while the level rewards are off.
  final LookChoice? look;

  Outfit withAvatar(String key) =>
      Outfit(avatarKey: key, shirt: shirt, hat: hat, look: look);
  Outfit withHat(Hat? hat) =>
      Outfit(avatarKey: avatarKey, shirt: shirt, hat: hat, look: look);
  Outfit withShirt(String? code) =>
      Outfit(avatarKey: avatarKey, shirt: code, hat: hat, look: look);
  Outfit withLook(LookChoice look) =>
      Outfit(avatarKey: avatarKey, shirt: shirt, hat: hat, look: look);

  bool hasSameLook(Outfit other) =>
      look?.frame == other.look?.frame &&
      look?.title == other.look?.title &&
      look?.color == other.look?.color &&
      listEquals(look?.badges, other.look?.badges);

  @override
  bool operator ==(Object other) =>
      other is Outfit &&
      other.avatarKey == avatarKey &&
      other.shirt == shirt &&
      other.hat == hat &&
      hasSameLook(other);

  @override
  int get hashCode => Object.hash(
    avatarKey,
    shirt,
    hat,
    look?.frame,
    look?.title,
    look?.color,
    Object.hashAll(look?.badges ?? const []),
  );
}

/// What a user can choose from.
class Wardrobe {
  const Wardrobe({
    required this.profile,
    required this.rewards,
    required this.shirts,
    this.hats,
    required this.gifts,
  });

  final FriendProfile profile;

  /// Null while the level rewards are off.
  final LevelRewards? rewards;

  /// Null while the shirts are off.
  final MyShirt? shirts;

  /// Null while the shop is off.
  final MyHats? hats;

  /// The avatars that the user got as a gift.
  final List<Gift> gifts;

  /// What the server has now.
  Outfit get worn => Outfit(
    avatarKey: profile.avatarKey,
    shirt: shirts?.worn,
    hat: hats?.worn,
    look: switch (rewards) {
      final rewards? => (
        frame: rewards.chosen.frame,
        title: rewards.chosen.title,
        color: rewards.chosen.color,
        badges: [
          // An earned badge can be taken away only together with its feature.
          ...rewards.chosen.badges.where(rewards.badges.contains),
        ].take(rewards.pins).toList(),
      ),
      null => null,
    },
  );

  /// Null for none, and for one that this version cannot draw.
  Shirt? shirtOf(String? code) => code == ownShirtCode
      ? shirts?.shirt
      : ReadyShirt.tryParse(
          code,
        )?.shirt.copyWith(number: shirts?.shirt?.number);

  /// The codes of the shirts, first the own design.
  List<String> get shirtCodes => [
    if (shirts?.shirt != null) ownShirtCode,
    for (final ready in shirts?.ready ?? const <ReadyShirt>[]) ready.code,
  ];

  /// The frames that the user has; each is a title too.
  List<LevelFrameKind> get frames => [
    for (final reward
        in rewards?.reached<FrameReward>() ?? const <FrameReward>[])
      reward.frame,
  ];

  /// The highest one keeps going up with the level.
  FrameChoice frameChoice(LevelFrameKind? kind) => kind == null
      ? const FrameChoice.none()
      : kind == frames.lastOrNull
      ? const FrameChoice.highest()
      : FrameChoice.of(kind);

  /// Something else from everything that the user has, without going bare.
  Outfit shuffle(Outfit current, Random random) {
    T? other<T>(Iterable<T> all, T? current) {
      final others = [
        for (final one in all)
          if (one != current) one,
      ];
      return others.isEmpty ? current : others[random.nextInt(others.length)];
    }

    final look = current.look;
    final rewards = this.rewards;
    final top = frames.lastOrNull;
    return Outfit(
      avatarKey: other([
        ...ProfileAvatar.drawnKeys,
        for (final gift in gifts) gift.code,
      ], ProfileAvatar.shownKey(current.avatarKey)),
      shirt: other(shirtCodes, current.shirt),
      hat: other(hats?.owned ?? const <Hat>[], current.hat),
      look: look == null || rewards == null
          ? look
          : (
              frame: frames.isEmpty
                  ? look.frame
                  : frameChoice(other(frames, look.frame.resolve(top))),
              title: frames.isEmpty
                  ? look.title
                  : frameChoice(other(frames, look.title.resolve(top))),
              color: other<FrameColor?>([
                null,
                for (final reward in rewards.reached<ColorReward>())
                  reward.color,
              ], look.color),
              badges: (rewards.badges.toList()..shuffle(random))
                  .take(rewards.pins)
                  .toList(),
            ),
    );
  }
}

/// The badges after a tap on [badge] while the place [slot] is chosen: it goes
/// there, changing places with the one there; from there it comes off. There is no
/// gap between them, so an empty place means the first empty one.
List<BadgeCode> pinBadge(List<BadgeCode> badges, BadgeCode badge, int slot) {
  final result = [...badges];
  final from = result.indexOf(badge);
  if (from == slot) return result..removeAt(from);
  if (slot >= result.length) {
    return result
      ..remove(badge)
      ..add(badge);
  }
  if (from >= 0) result[from] = result[slot];
  result[slot] = badge;
  return result;
}
