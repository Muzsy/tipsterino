import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/play/play.dart';

/// Opens the friends and their messages, beside the bell. Nothing for guests,
/// and while the friends are on the profile.
class FriendsButton extends ConsumerWidget {
  const FriendsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authNotifierProvider).status != AuthStatus.authenticated ||
        !ref.watch(playHubEnabledProvider)) {
      return const SizedBox.shrink();
    }
    return GuideTarget(
      spot: GuideSpot.friends,
      child: IconButton(
        icon: NewsBadge(
          count: ref.watch(newsProvider).friends,
          child: const Icon(Icons.group_outlined),
        ),
        tooltip: AppLocalizations.of(context)!.friends_title,
        onPressed: () => context.pushNamed('friends'),
      ),
    );
  }
}
