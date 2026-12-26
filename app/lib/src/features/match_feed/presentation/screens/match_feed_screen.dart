import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';

import '../state/match_feed_providers.dart';
import '../widgets/feed_card_list.dart';
import '../widgets/feed_invite_card.dart';

/// Every match of the last days that the user or a friend tipped on. While the
/// feature is off, its address leads to the home screen.
class MatchFeedScreen extends ConsumerWidget {
  const MatchFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider);
    // Not isMatchFeedOnProvider: that is also off while the session is loading.
    if (settings.valueOrNull?['feed_enabled'] != 1) {
      if (settings.hasValue && !settings.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.go('/home');
        });
      }
      return Scaffold(
        appBar: AppBar(),
        body: settings.hasError && !settings.isLoading
            ? MessageView(
                text: loc.feed_load_error,
                actionLabel: loc.common_retry,
                onAction: () => ref.invalidate(appSettingsProvider),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final state = ref.watch(matchFeedProvider);
    final cards = state.valueOrNull;
    final hasNoFriends =
        ref.watch(acceptedFriendsProvider).valueOrNull?.isEmpty ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(loc.feed_title)),
      body: cards != null && !state.hasError
          ? RefreshIndicator(
              onRefresh: () async {
                try {
                  ref.invalidate(matchFeedProvider);
                  await ref.read(matchFeedProvider.future);
                } catch (_) {
                  // The screen shows the failure from the provider's state.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (cards.isEmpty)
                    MessageView(
                      text: loc.feed_empty,
                      actionLabel: loc.feed_tip,
                      onAction: () => context.go('/matches'),
                    )
                  else
                    FeedCardList(cards),
                  if (hasNoFriends) const FeedInviteCard(),
                  ListTile(
                    leading: const Icon(Icons.visibility_outlined),
                    title: Text(loc.feed_shared_info),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed('settings'),
                  ),
                ],
              ),
            )
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: loc.feed_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(matchFeedProvider),
            ),
    );
  }
}
