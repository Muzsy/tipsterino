import 'package:flutter/material.dart';

import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';

import '../../domain/user_profile.dart';
import 'level_chip.dart';

/// Who a profile is of: the avatar with the shirt, the name and the level.
class ProfilePanel extends StatelessWidget {
  const ProfilePanel({super.key, required this.profile, this.email});

  final UserProfile profile;

  /// Only of the signed-in user.
  final String? email;

  @override
  Widget build(BuildContext context) {
    final email = this.email;
    return ScoreboardPanel(
      colors: AppSkin.of(context).style.friendScene,
      picture: PopIn(child: Center(child: ProfilePicture(profile.profile))),
      children: [
        Builder(
          // The colours of the text are those of the panel.
          builder: (context) => Column(
            children: [
              Text(
                profile.profile.nickname,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (email != null)
                Text(email, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        if (profile.level case final level?)
          LevelChip(level, userId: profile.profile.id),
      ],
    );
  }
}
