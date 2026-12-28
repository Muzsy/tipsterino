import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';

/// Lets the user choose an avatar for [nickname]. Null when closed.
Future<String?> showAvatarPicker(
  BuildContext context, {
  required String nickname,
  required String? selected,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Text(
            AppLocalizations.of(context)!.auth_avatar_sheet_title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          AvatarChoices(
            nickname: nickname,
            selected: selected,
            onSelected: Navigator.of(context).pop,
          ),
        ],
      ),
    ),
  ),
);

/// All avatars, the selected one with a ring around it.
class AvatarChoices extends StatelessWidget {
  const AvatarChoices({
    super.key,
    required this.nickname,
    required this.selected,
    required this.onSelected,
  });

  final String nickname;
  final String? selected;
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
        for (final key in ProfileAvatar.keys)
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
