import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/changing_room/changing_room.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';

import '../../domain/user_profile.dart';
import 'level_chip.dart';

/// Who a profile is of: the avatar with the shirt, the name and the level.
class ProfilePanel extends StatelessWidget {
  const ProfilePanel({
    super.key,
    required this.profile,
    this.email,
    this.onChangeLook,
  });

  final UserProfile profile;

  /// Only of the signed-in user.
  final String? email;

  /// Opens the changing room, of the signed-in user only. Its sign hangs on the
  /// panel, and a tap on the picture leads there too.
  final VoidCallback? onChangeLook;

  @override
  Widget build(BuildContext context) {
    final email = this.email;
    final onChangeLook = this.onChangeLook;
    final picture = ProfilePicture(profile.profile);
    final panel = ScoreboardPanel(
      colors: AppSkin.of(context).style.friendScene,
      picture: PopIn(
        child: Center(
          child: onChangeLook == null
              ? picture
              : Padding(
                  // The sign hangs beside the shirt and above its sleeve.
                  padding: const EdgeInsets.only(
                    top: ChangingRoomSign.height - 14,
                  ),
                  child: Semantics(
                    button: true,
                    label: AppLocalizations.of(context)!.room_open,
                    excludeSemantics: true,
                    onTap: onChangeLook,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onChangeLook,
                        child: picture,
                      ),
                    ),
                  ),
                ),
        ),
      ),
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
    if (onChangeLook == null) return panel;
    return Stack(
      children: [
        panel,
        Positioned(top: 6, right: 4, child: ChangingRoomSign(onChangeLook)),
      ],
    );
  }
}
