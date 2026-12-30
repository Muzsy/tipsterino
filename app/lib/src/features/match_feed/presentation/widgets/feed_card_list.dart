import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';

import '../../domain/match_card.dart';
import '../state/match_feed_providers.dart';
import 'feed_card_view.dart';

/// Cards below each other. Loads them again when a match on them kicks off.
class FeedCardList extends ConsumerWidget {
  const FeedCardList(this.cards, {super.key});

  final List<FeedCard> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(clockProvider, (_, next) {
      final now = next.valueOrNull;
      if (now == null || ref.read(matchFeedProvider).isLoading) return;
      if (cards.any(
        (card) => !card.isRevealed && !now.isBefore(card.kickoffAt),
      )) {
        ref.invalidate(matchFeedProvider);
      }
    });
    final now = ref.watchNow();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in cards)
          FeedCardView(key: ValueKey(card.fixtureId), card: card, now: now),
      ],
    );
  }
}
