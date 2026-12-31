import 'package:flutter/material.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';

enum PenaltyPose {
  ready(Size(120, 144)),

  /// Both hands over the head.
  up(Size(120, 144)),

  /// Stretched out to the left.
  dive(Size(170, 120)),

  /// Only what kicks the ball.
  foot(Size(130, 150));

  const PenaltyPose(this.size);

  /// Of the drawing.
  final Size size;
}

/// A player of the penalty duel, the way the current look draws them.
class PenaltyFigure extends StatelessWidget {
  const PenaltyFigure({
    super.key,
    required this.profile,
    required this.pose,
    this.isMirrored = false,
  });

  /// Null for the machine.
  final FriendProfile? profile;
  final PenaltyPose pose;

  /// Turned to the other side. A picture on it stays readable.
  final bool isMirrored;

  /// The name of the drawings of a player.
  static String nameOf(FriendProfile? profile) {
    if (profile == null) return 'robot';
    final key = ProfileAvatar.shownKey(profile.avatarKey);
    return AppLook.penaltyFigures.contains(key) ? key : 'neutral';
  }

  /// Where any other avatar goes on the drawing.
  static ({Offset center, double radius}) _headOf(
    AppLook look,
    PenaltyPose pose,
  ) => switch (look) {
    _ when pose == PenaltyPose.foot => (
      center: const Offset(62, 88),
      radius: 46,
    ),
    AppLook.buttons when pose == PenaltyPose.dive => (
      center: const Offset(108, 66),
      radius: 44,
    ),
    AppLook.calm when pose == PenaltyPose.dive => (
      center: const Offset(88, 63),
      radius: 38,
    ),
    AppLook.arcade when pose == PenaltyPose.dive => (
      center: const Offset(60, 62),
      radius: 30,
    ),
    _ when pose == PenaltyPose.dive => (
      center: const Offset(63, 53),
      radius: 30,
    ),
    AppLook.buttons => (center: const Offset(60, 84), radius: 48),
    AppLook.calm => (center: const Offset(60, 71), radius: 38),
    _ => (center: const Offset(60, 44), radius: 30),
  };

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    final profile = this.profile;
    final name = nameOf(profile);
    final isNeutral = name == 'neutral';
    final hasDrawing =
        !isNeutral || pose != PenaltyPose.foot || !look.playsWithPieces;
    final head = isNeutral && (pose != PenaltyPose.foot || look.playsWithPieces)
        ? _headOf(look, pose)
        : null;
    return ExcludeSemantics(
      child: FittedBox(
        child: SizedBox.fromSize(
          size: pose.size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (hasDrawing)
                Positioned.fill(
                  child: Transform.flip(
                    flipX: isMirrored,
                    child: Image.asset(
                      look.penaltyAsset('${name}_${pose.name}'),
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              if (head != null && profile != null)
                Positioned.fromRect(
                  rect: Rect.fromCircle(
                    center: isMirrored
                        ? Offset(
                            pose.size.width - head.center.dx,
                            head.center.dy,
                          )
                        : head.center,
                    radius: head.radius,
                  ),
                  child: ProfileAvatar.wearing(
                    profile: profile,
                    look: null,
                    radius: head.radius,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The face of a side beside its name: the avatar with everything the user wears.
class PenaltyFace extends StatelessWidget {
  const PenaltyFace({super.key, required this.profile, required this.size});

  /// Null for the machine.
  final FriendProfile? profile;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: switch (profile) {
      null => RobotPicture(height: size),
      final profile => ProfileAvatar(profile: profile, radius: size / 2),
    },
  );
}
