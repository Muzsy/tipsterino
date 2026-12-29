import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';

/// Lets the user choose an avatar for [nickname]. Null when closed.
Future<String?> showAvatarPicker(
  BuildContext context, {
  required String nickname,
  required String? selected,
  List<String> gifts = const [],
}) => showAppSheet<String>(
  context,
  title: AppLocalizations.of(context)!.auth_avatar_sheet_title,
  builder: (context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    child: AvatarChoices(
      nickname: nickname,
      selected: selected,
      gifts: gifts,
      onSelected: Navigator.of(context).pop,
    ),
  ),
);

/// All avatars, the selected one with a ring around it.
class AvatarChoices extends StatelessWidget {
  const AvatarChoices({
    super.key,
    required this.nickname,
    required this.selected,
    this.gifts = const [],
    required this.onSelected,
  });

  final String nickname;
  final String? selected;

  /// Avatars that only this user has, after the ones of everybody.
  final List<String> gifts;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final shown = selected == null ? null : ProfileAvatar.shownKey(selected);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final key in [...ProfileAvatar.keys, ...gifts])
          Semantics(
            label: loc.avatarName(skin.look, key),
            button: true,
            selected: key == shown,
            excludeSemantics: true,
            onTap: () => onSelected(key),
            child: InkWell(
              key: ValueKey('avatar_$key'),
              customBorder: const CircleBorder(),
              onTap: () => onSelected(key),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 3,
                    color: key == shown
                        ? skin.palette.link
                        : Colors.transparent,
                  ),
                ),
                child: ProfileAvatar.wearing(
                  look: null,
                  radius: 32,
                  profile: FriendProfile(
                    id: '',
                    nickname: nickname,
                    avatarKey: key,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
