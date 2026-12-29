import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/ringed_avatar.dart';

import '../state/shirts_providers.dart';
import 'shirt_picture.dart';

/// The avatar of a player in a list, and the shirt beside it. When nobody of the
/// list has a shirt, only the avatar takes place.
class PlayerPicture extends ConsumerWidget {
  const PlayerPicture({
    super.key,
    required this.profile,
    required this.listedIds,
    this.radius = 20,
  });

  /// Null for a player whose profile cannot be seen.
  final FriendProfile? profile;

  /// Of everybody in the list, so the names stay below each other.
  final Iterable<String> listedIds;

  /// Of the avatar.
  final double radius;

  static const _shirtWidth = 34.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatar = ProfileAvatar(
      profile: profile ?? const FriendProfile(id: '', nickname: ''),
      radius: radius,
    );
    final hasShirts = [
      for (final id in listedIds) ref.watch(shirtProvider(id)).valueOrNull,
    ].any((shirt) => shirt != null);
    if (!hasShirts) return avatar;
    final shirt = ref.watch(shirtProvider(profile?.id ?? '')).valueOrNull;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        avatar,
        SizedBox(
          width: _shirtWidth,
          child: shirt == null ? null : ShirtPicture(shirt, width: _shirtWidth),
        ),
      ],
    );
  }
}

/// The big avatar of a profile, in front of the shirt when there is one.
class ProfilePicture extends ConsumerWidget {
  const ProfilePicture(this.profile, {super.key});

  final FriendProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avatar = RingedAvatar(profile: profile, radius: 48);
    final shirt = ref.watch(shirtProvider(profile.id)).valueOrNull;
    if (shirt == null) return avatar;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [
        avatar,
        ShirtPicture(shirt, name: profile.nickname, width: 128),
      ],
    );
  }
}
