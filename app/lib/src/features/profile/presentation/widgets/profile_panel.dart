import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/changing_room/changing_room.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../../domain/user_profile.dart';
import 'level_chip.dart';
import 'profile_pitch.dart';

/// Who a profile is of: the name and the level, and the avatar with the shirt on
/// the pitch at the bottom.
class ProfilePanel extends StatelessWidget {
  /// Of another player.
  const ProfilePanel({super.key, required this.profile})
    : email = null,
      board = null,
      onChangeLook = null,
      onOpenLevels = null;

  /// Of the signed-in user. The sign of the changing room hangs on it, and a tap
  /// on the picture leads there too.
  const ProfilePanel.own({
    super.key,
    required this.profile,
    required this.email,
    required this.board,
    required VoidCallback this.onChangeLook,
    required this.onOpenLevels,
  });

  final UserProfile profile;
  final String? email;

  /// The XP. Null until it is known.
  final TaskBoard? board;
  final VoidCallback? onChangeLook;

  /// Shows what the levels give. Null while they give nothing.
  final VoidCallback? onOpenLevels;

  /// From here the name is beside the picture.
  static const _wideWidth = 680.0;

  /// Below this, with the usual text size, a name does not fit beside the sign.
  static const _narrowWidth = 300.0;

  @override
  Widget build(BuildContext context) => ScenePanel(
    colors: AppSkin.of(context).style.friendScene,
    child: LayoutBuilder(
      builder: (context, constraints) => _content(
        context,
        isWide: constraints.maxWidth >= _wideWidth,
        isNarrow:
            constraints.maxWidth <
            MediaQuery.textScalerOf(context).scale(_narrowWidth),
      ),
    ),
  );

  Widget _content(
    BuildContext context, {
    required bool isWide,
    required bool isNarrow,
  }) {
    final onChangeLook = this.onChangeLook;
    final isOwn = onChangeLook != null;
    final sign = isOwn
        // The name needs its place beside it.
        ? MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: ChangingRoomSign(onChangeLook),
          )
        : null;
    final level = profile.level;
    final chip = level == null
        ? null
        : LevelChip(level, userId: profile.profile.id);
    final email = this.email;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ColoredBox(
          // Hides the big squares of the pattern behind the letters.
          color: skin.look == AppLook.arcade
              ? skin.style.friendScene.ground
              : const Color(0x00000000),
          child: Text(profile.profile.nickname, style: textTheme.headlineSmall),
        ),
        if (email != null) Text(email, style: textTheme.bodySmall),
      ],
    );
    final picture = _picture(context);
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: isOwn
              ? ProfilePitch(board: board, onTap: onOpenLevels)
              : const ProfilePitch.ofOther(),
        ),
        Padding(
          padding: EdgeInsets.only(
            bottom:
                ProfilePitch.heightOf(context, isOwn: isOwn) -
                ProfilePitch.standing,
          ),
          child: isWide
              ? Padding(
                  padding: const EdgeInsets.only(left: 20, top: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: ProfilePitch.standing + 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 4,
                            children: [name, ?chip],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 22),
                          child: Center(heightFactor: 1, child: picture),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (sign != null && isNarrow)
                      Align(alignment: Alignment.topRight, child: sign),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              isNarrow ? 4 : 14,
                              sign == null || isNarrow ? 16 : 0,
                              0,
                            ),
                            child: name,
                          ),
                        ),
                        if (sign != null && !isNarrow)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(0, 6, 4, 0),
                            child: sign,
                          ),
                      ],
                    ),
                    if (chip != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: chip,
                      ),
                    const SizedBox(height: 4),
                    Center(child: picture),
                  ],
                ),
        ),
        if (isWide && sign != null) Positioned(top: 6, right: 4, child: sign),
      ],
    );
  }

  /// The avatar and the shirt with their shadow on the grass.
  Widget _picture(BuildContext context) {
    final onChangeLook = this.onChangeLook;
    final picture = PopIn(
      child: Stack(
        children: [
          const Positioned(
            left: 14,
            right: 14,
            bottom: 4,
            height: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 9)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: ProfilePicture(profile.profile),
          ),
        ],
      ),
    );
    if (onChangeLook == null) return picture;
    return Semantics(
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
    );
  }
}
