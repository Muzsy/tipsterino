import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/friendship.dart';
import 'profile_avatar.dart';

/// List item for an accepted friend row.
///
/// Opens the chat, the avatar opens the profile.
class FriendListItem extends StatelessWidget {
  const FriendListItem({
    super.key,
    required this.friendship,
    required this.onMessage,
    required this.onOpenProfile,
    required this.onRemove,
    this.isRemovalInProgress = false,
    this.unreadCount = 0,
  });

  final Friendship friendship;
  final VoidCallback onMessage;
  final VoidCallback onOpenProfile;
  final VoidCallback onRemove;
  final bool isRemovalInProgress;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final nickname = friendship.profile.nickname;
    final loc = AppLocalizations.of(context)!;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onMessage,
        leading: IconButton(
          padding: EdgeInsets.zero,
          tooltip: loc.friends_open_profile,
          onPressed: onOpenProfile,
          icon: ProfileAvatar(profile: friendship.profile),
        ),
        title: Text(nickname, style: theme.textTheme.bodyLarge),
        trailing: isRemovalInProgress
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Badge.count(
                      count: unreadCount,
                      isLabelVisible: unreadCount > 0,
                      child: const Icon(Icons.chat_outlined),
                    ),
                    tooltip: unreadCount > 0
                        ? '${loc.friends_open_chat}, '
                              '${loc.friends_unread(unreadCount)}'
                        : loc.friends_open_chat,
                    onPressed: onMessage,
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.person_remove_outlined,
                      color: colorScheme.error,
                    ),
                    tooltip: loc.friends_remove,
                    onPressed: onRemove,
                  ),
                ],
              ),
      ),
    );
  }
}
