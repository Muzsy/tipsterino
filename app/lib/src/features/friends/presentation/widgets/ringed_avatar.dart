import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/scene_ink.dart';

import '../../domain/friend_profile.dart';
import 'profile_avatar.dart';

/// An avatar in a scene. The white ring keeps a frame apart from a ground of the
/// same colour.
class RingedAvatar extends StatelessWidget {
  const RingedAvatar({super.key, required this.profile, required this.radius});

  final FriendProfile profile;

  /// Without the ring.
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: const BoxDecoration(
      color: SceneInk.white,
      shape: BoxShape.circle,
    ),
    child: ProfileAvatar(profile: profile, radius: radius),
  );
}
