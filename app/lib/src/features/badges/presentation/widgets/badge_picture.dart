import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/badge.dart';

/// The round picture of a badge, a lock while it is not earned.
class BadgePicture extends StatelessWidget {
  const BadgePicture(
    this.code, {
    super.key,
    required this.radius,
    this.isEarned = true,
  });

  final BadgeCode code;
  final double radius;
  final bool isEarned;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final colors = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: isEarned
          ? palette.primary
          : colors.surfaceContainerHighest,
      foregroundColor: isEarned ? palette.onPrimary : colors.onSurfaceVariant,
      child: Icon(isEarned ? _icon : Icons.lock_outline, size: radius),
    );
  }

  IconData get _icon => switch (code) {
    BadgeCode.firstHit => Icons.flag,
    BadgeCode.hits25 => Icons.visibility,
    BadgeCode.hits100 => Icons.gps_fixed,
    BadgeCode.longOdds => Icons.bolt,
    BadgeCode.goalFeast => Icons.sports_soccer,
    BadgeCode.comeback => Icons.replay,
    BadgeCode.tasks10 => Icons.task_alt,
    BadgeCode.tasks50 => Icons.workspace_premium,
    BadgeCode.streak3 => Icons.local_fire_department_outlined,
    BadgeCode.streak7 => Icons.local_fire_department,
    BadgeCode.streak15 => Icons.whatshot,
    BadgeCode.challengeWins5 => Icons.emoji_events,
  };
}
