import 'package:flutter/material.dart';

import '../../domain/friend_profile.dart';

/// Round avatar of a user. Falls back to the initials of the nickname.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 20});

  /// Values of `avatar_key` that can be chosen.
  static const keys = ['neutral', 'golden_mask', 'arcade'];

  /// Readable form of an avatar key.
  static String label(String key) => key
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');

  final FriendProfile profile;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, background) = switch (profile.avatarKey) {
      'golden_mask' => (Icons.theater_comedy, const Color(0xFFB8860B)),
      'arcade' => (Icons.sports_esports, const Color(0xFF6A1B9A)),
      _ => (null, theme.colorScheme.primaryContainer),
    };
    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      foregroundColor: icon == null
          ? theme.colorScheme.onPrimaryContainer
          : Colors.white,
      child: icon == null
          ? Text(
              profile.initials,
              style: TextStyle(
                fontSize: radius * 0.7,
                fontWeight: FontWeight.bold,
              ),
            )
          : Icon(icon, size: radius * 1.2),
    );
  }
}
