import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../state/news_provider.dart';
import 'news_badge.dart';

/// Opens the notifications, on the title bar of every main screen. Nothing for
/// guests.
class NotificationsBell extends ConsumerWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authNotifierProvider).status != AuthStatus.authenticated) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context)!;
    final count = ref.watch(newsProvider).notifications;
    return IconButton(
      icon: NewsBadge(
        count: count,
        child: const Icon(Icons.notifications_outlined),
      ),
      tooltip: count > 0 ? loc.home_unread_events(count) : loc.eventsInboxTitle,
      onPressed: () => context.pushNamed('events'),
    );
  }
}
