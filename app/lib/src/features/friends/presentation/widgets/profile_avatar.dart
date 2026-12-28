import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/period_results_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/place_mark.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/friend_profile.dart';

/// Round avatar of a user, drawn by the current look. Without a drawing it shows
/// the initials of the nickname. The first three of the last month have a mark.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 20});

  /// Values of `avatar_key` that every look has a drawing for.
  static const drawnKeys = ['fox', 'bear', 'owl', 'frog', 'bunny', 'cat'];

  /// The initials.
  static const monogramKey = 'neutral';

  /// Values of `avatar_key` that can be chosen.
  static const keys = [...drawnKeys, monogramKey];

  /// Of a new user.
  static const initialKey = 'fox';

  /// The entry of [keys] that is shown for a stored value.
  static String shownKey(String? stored) => switch (stored) {
    // Avatars of the first version.
    'golden_mask' => 'owl',
    'arcade' => 'cat',
    _ when drawnKeys.contains(stored) => stored!,
    _ => monogramKey,
  };

  final FriendProfile profile;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = ref.watch(
      monthWinnersProvider.select(
        (winners) => winners.valueOrNull?[profile.id],
      ),
    );
    final picture = _picture(context);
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

  Widget _picture(BuildContext context) {
    final skin = AppSkin.of(context);
    final key = shownKey(profile.avatarKey);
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
                skin.look.avatarAsset(key),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
    );
  }
}
