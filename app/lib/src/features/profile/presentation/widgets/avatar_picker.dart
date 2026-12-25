import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';

/// Lets the user choose an avatar for [nickname]. Null when closed.
Future<String?> showAvatarPicker(
  BuildContext context, {
  required String nickname,
  required String? selected,
}) => showModalBottomSheet<String>(
  context: context,
  builder: (context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Text(
              loc.auth_avatar_sheet_title,
              style: theme.textTheme.titleLarge,
            ),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final key in ProfileAvatar.keys)
                  Semantics(
                    label: ProfileAvatar.label(key),
                    button: true,
                    selected: key == selected,
                    child: InkWell(
                      key: ValueKey('avatar_$key'),
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(key),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            width: 2,
                            color: key == selected
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                          ),
                        ),
                        child: ProfileAvatar(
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
            ),
          ],
        ),
      ),
    );
  },
);
