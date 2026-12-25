import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';

import 'safety_actions.dart';
import 'safety_providers.dart';

/// The users blocked by the signed-in user, each with an unblock button.
class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(loc.safety_blocked_users)),
      body: ref
          .watch(blockedUsersProvider)
          .when(
            data: (users) => users.isEmpty
                ? Center(child: Text(loc.safety_blocked_empty))
                : ListView(
                    children: [
                      for (final user in users)
                        ListTile(
                          leading: ProfileAvatar(profile: user),
                          title: Text(user.nickname),
                          trailing: TextButton(
                            onPressed: () => unblockUser(context, ref, user),
                            child: Text(loc.safety_unblock),
                          ),
                        ),
                    ],
                  ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(loc.safety_error),
                  TextButton(
                    onPressed: () => ref.invalidate(blockedUsersProvider),
                    child: Text(loc.common_retry),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
