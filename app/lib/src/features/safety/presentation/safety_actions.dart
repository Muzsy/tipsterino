import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';

import '../data/safety_repository.dart';
import 'report_dialog.dart';
import 'safety_providers.dart';

/// Asks for a confirmation, then blocks [user]. Returns whether it happened.
Future<bool> confirmAndBlockUser(
  BuildContext context,
  WidgetRef ref,
  FriendProfile user,
) async {
  final loc = AppLocalizations.of(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(loc.safety_block_title(user.nickname)),
      content: Text(loc.safety_block_body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(loc.common_cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(loc.safety_block),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  final repository = ref.read(safetyRepositoryProvider);
  final blocked = await _run(
    context,
    () => repository!.blockUser(user.id),
    loc.safety_block_done,
  );
  if (blocked && context.mounted) _refresh(ref, user.id);
  return blocked;
}

Future<void> unblockUser(
  BuildContext context,
  WidgetRef ref,
  FriendProfile user,
) async {
  final repository = ref.read(safetyRepositoryProvider);
  final unblocked = await _run(
    context,
    () => repository!.unblockUser(user.id),
    AppLocalizations.of(context)!.safety_unblock_done,
  );
  if (unblocked && context.mounted) _refresh(ref, user.id);
}

/// Opens the report form and tells the result.
Future<void> reportContent(
  BuildContext context, {
  required ReportTarget target,
  required String targetId,
}) async {
  final result = await showDialog<ReportResult>(
    context: context,
    builder: (context) => ReportDialog(target: target, targetId: targetId),
  );
  if (result == null || !context.mounted) return;
  final loc = AppLocalizations.of(context)!;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(switch (result) {
        ReportResult.reported => loc.safety_report_done,
        ReportResult.duplicate => loc.safety_report_duplicate,
        ReportResult.tooMany => loc.safety_report_rate_limited,
      }),
    ),
  );
}

void _refresh(WidgetRef ref, String userId) {
  ref.invalidate(blockedUsersProvider);
  ref.invalidate(acceptedFriendsProvider);
  ref.invalidate(incomingFriendRequestsProvider);
  ref.invalidate(friendSearchResultsProvider);
  ref.invalidate(publicProfileProvider(userId));
}

Future<bool> _run(
  BuildContext context,
  Future<void> Function() action,
  String doneMessage,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final errorMessage = AppLocalizations.of(context)!.safety_error;
  try {
    await action();
    messenger.showSnackBar(SnackBar(content: Text(doneMessage)));
    return true;
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(errorMessage)));
    return false;
  }
}
