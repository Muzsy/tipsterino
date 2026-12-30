import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/gifts/domain/gift.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/period_results_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/place_mark.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/level_frame.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/avatar_head.dart';
import '../../domain/friend_profile.dart';

/// Round avatar of a user, drawn by the current look. Without a drawing it shows
/// the initials of the nickname. Around it is the frame that the user wears, on it the hat, and
/// the first three of the last month have a mark.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 20})
    : look = null,
      hat = null,
      _isPreview = false;

  /// With this look, and without anything else of the user. For choosing.
  const ProfileAvatar.wearing({
    super.key,
    required this.profile,
    required this.look,
    this.hat,
    this.radius = 20,
  }) : _isPreview = true;

  /// Values of `avatar_key` that every look has a drawing for.
  static const drawnKeys = ['fox', 'bear', 'owl', 'frog', 'bunny', 'cat'];

  /// The initials.
  static const monogramKey = 'neutral';

  /// Values of `avatar_key` that can be chosen.
  static const keys = [...drawnKeys, monogramKey];

  /// Of a new user.
  static const initialKey = 'fox';

  /// The entry of [keys], or the gift, that is shown for a stored value.
  static String shownKey(String? stored) => switch (stored) {
    // Avatars of the first version.
    'golden_mask' => 'owl',
    'arcade' => 'cat',
    _ when drawnKeys.contains(stored) => stored!,
    _ when Gift.avatarOf(stored) != null => stored!,
    _ => monogramKey,
  };

  /// Where the hat of [profile] sits.
  static HatSeat seatOf(BuildContext context, FriendProfile profile) =>
      hatSeatOf(AppSkin.of(context).look, shownKey(profile.avatarKey));

  final FriendProfile profile;
  final double radius;
  final LevelLook? look;
  final Hat? hat;
  final bool _isPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_isPreview) return _framed(context, look, hat);
    final place = ref.watch(
      monthWinnersProvider.select(
        (winners) => winners.valueOrNull?[profile.id],
      ),
    );
    final picture = _framed(
      context,
      ref.watch(lookProvider(profile.id)).valueOrNull,
      ref.watch(hatProvider(profile.id)).valueOrNull,
    );
    if (place == null) return picture;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        picture,
        Positioned(
          right: -2,
          bottom: -2,
          child: Semantics(
            label: AppLocalizations.of(context)!.medals_month(place),
            excludeSemantics: true,
            child: PlaceMark(place: place, size: radius * 0.8),
          ),
        ),
      ],
    );
  }

  /// Up to this there is a list around it, without a place for a hat over it.
  static const _largestInList = 28.0;

  Widget _framed(BuildContext context, LevelLook? look, Hat? hat) {
    if (hat == null || radius > _largestInList) {
      return _dressed(context, look, hat, radius);
    }
    final seat = seatOf(context, profile);
    return SizedBox.square(
      dimension: radius * 2,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: _dressed(
          context,
          look,
          hat,
          radius * math.max(0.76, 1 / (1 + seat.over)),
        ),
      ),
    );
  }

  Widget _dressed(
    BuildContext context,
    LevelLook? look,
    Hat? hat,
    double radius,
  ) => HatOn(
    hat: hat,
    diameter: radius * 2,
    seat: seatOf(context, profile),
    isFramed: look?.frame != null,
    child: FramedPicture(
      radius: radius,
      look: look,
      hasHat: hat != null,
      picture: (radius) => _picture(context, radius, hasHat: hat != null),
    ),
  );

  Widget _picture(BuildContext context, double radius, {required bool hasHat}) {
    final skin = AppSkin.of(context);
    final key = shownKey(profile.avatarKey);
    final asset = switch (Gift.avatarOf(key)) {
      // A gift is the same in every look.
      final gift? => 'assets/gifts/${gift.name}.svg',
      _ => skin.look.avatarAsset(key),
    };
    return CircleAvatar(
      radius: radius,
      backgroundColor: skin.palette.tint,
      foregroundColor: skin.palette.ink,
      child: key == monogramKey
          ? Text(
              profile.initials,
              style: TextStyle(
                fontSize: radius * 0.7,
                fontWeight: FontWeight.bold,
              ),
            )
          : ClipOval(
              child: SvgPicture.asset(
                hasHat && hatSeatOf(skin.look, key).isBare
                    ? asset.replaceFirst('.svg', '_bare.svg')
                    : asset,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
    );
  }
}
