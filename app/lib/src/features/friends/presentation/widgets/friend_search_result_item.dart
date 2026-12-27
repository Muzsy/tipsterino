import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/friend_search_result.dart';
import '../../domain/friend_status.dart';
import 'profile_avatar.dart';

/// List item for a public profile search result within the friends feature.
///
/// Shows the profile nickname with initials-based avatar fallback,
/// the current friendship status, and appropriate action buttons.
class FriendSearchResultItem extends StatelessWidget {
  const FriendSearchResultItem({
    super.key,
    required this.result,
    required this.onSendRequest,
    required this.onOpenProfile,
    required this.onAccept,
    required this.onWithdraw,
    required this.onOpenChat,
    this.isProcessing = false,
  });

  final FriendSearchResult result;
  final VoidCallback onSendRequest;
  final VoidCallback onOpenProfile;
  final VoidCallback onAccept;
  final VoidCallback onWithdraw;
  final VoidCallback onOpenChat;
  final bool isProcessing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final loc = AppLocalizations.of(context)!;
    final nickname = result.profile.nickname;
    final status = _statusLabel(loc);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        // Leaves more room for the name on a narrow phone.
        contentPadding: const EdgeInsets.only(left: 12, right: 8),
        horizontalTitleGap: 12,
        onTap: onOpenProfile,
        leading: ProfileAvatar(profile: result.profile),
        title: Text(nickname, style: theme.textTheme.bodyLarge),
        subtitle: status == null
            ? null
            : Text(
                status,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
        trailing: _actionButton(context, loc, colorScheme),
      ),
    );
  }

  String? _statusLabel(AppLocalizations loc) {
    if (result.isFriend) return loc.friends_status_friend;
    // A rejection is not revealed to the requester.
    if (result.isRequester && result.status != null) {
      return loc.friends_status_request_sent;
    }
    if (result.status == FriendStatus.pending) {
      return loc.friends_status_request_received;
    }
    return null;
  }

  Widget? _actionButton(
    BuildContext context,
    AppLocalizations loc,
    ColorScheme colorScheme,
  ) {
    if (isProcessing) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (result.isFriend) {
      return IconButton(
        icon: const Icon(Icons.chat_outlined),
        tooltip: loc.friends_open_chat,
        onPressed: onOpenChat,
      );
    }

    if (result.canAccept) {
      return IconButton(
        icon: Icon(Icons.check_circle_outline, color: colorScheme.secondary),
        tooltip: loc.friends_accept,
        onPressed: onAccept,
      );
    }

    if (result.canWithdraw) {
      return IconButton(
        icon: const Icon(Icons.undo),
        tooltip: loc.friends_withdraw_request,
        onPressed: onWithdraw,
      );
    }

    if (result.canSendRequest) {
      return FilledButton(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: onSendRequest,
        child: Text(loc.friends_add),
      );
    }

    return null;
  }
}
