import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/shared/widgets/load_error_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../state/match_feed_providers.dart';
import 'feed_card_list.dart';
import 'feed_invite_card.dart';

/// The first cards for the home screen. Hidden while the feature is off and
/// while there is nothing to show.
class MatchFeedBlock extends ConsumerWidget {
  const MatchFeedBlock({super.key});

  static const _count = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isMatchFeedOnProvider)) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(matchFeedProvider);
    final cards = state.valueOrNull ?? const [];
    final hasError = state.hasError && !state.isLoading;
    final hasNoFriends =
        ref.watch(acceptedFriendsProvider).valueOrNull?.isEmpty ?? false;
    if (!hasError && cards.isEmpty && !hasNoFriends) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          loc.feed_title,
          actionLabel: cards.isEmpty ? null : loc.tasks_all,
          onAction: () => context.pushNamed('matchFeed'),
        ),
        if (hasError)
          LoadErrorCard(onRetry: () => ref.invalidate(matchFeedProvider))
        else
          FeedCardList(cards.take(_count).toList()),
        if (hasNoFriends) const FeedInviteCard(),
      ],
    );
  }
}
