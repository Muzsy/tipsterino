import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/matches/presentation/widgets/match_frame.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/match_card.dart';
import 'outcome_tippers.dart';

/// One match: how many friends tipped, and from the kickoff who tipped what.
class FeedCardView extends StatelessWidget {
  const FeedCardView({super.key, required this.card, required this.now});

  final FeedCard card;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final FeedCard(:homeGoals, :awayGoals, :kickoffAt) = card;
    return MatchFrame(
      linkedFixtureId: card.fixtureId,
      leagueName: card.leagueName,
      status: !card.isRevealed
          ? loc.day(kickoffAt.toLocal())
          : card.result == null
          ? loc.feed_started
          : loc.feed_finished,
      homeTeam: card.homeTeam,
      awayTeam: card.awayTeam,
      center: !card.isRevealed
          ? loc.time(kickoffAt)
          : homeGoals == null || awayGoals == null
          ? '–'
          : '$homeGoals–$awayGoals',
      child: card.isRevealed ? _Tips(card) : _HiddenTips(card, now),
    );
  }
}

/// Before the kickoff: one face-down sticker for each friend who tipped.
class _HiddenTips extends StatelessWidget {
  const _HiddenTips(this.card, this.now);

  static const _maxStickers = 5;

  final FeedCard card;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final palette = AppSkin.of(context).palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              for (var i = 0; i < card.friendCount.clamp(1, _maxStickers); i++)
                Container(
                  width: 40,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '?',
                    style: textTheme.titleLarge?.copyWith(
                      color: palette.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          loc.feed_friends_tipped(card.friendCount),
          textAlign: TextAlign.center,
          style: textTheme.titleSmall,
        ),
        Text(
          loc.feed_hidden_info,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: 4),
        if (card.myOutcomes.isNotEmpty)
          Text(
            loc.feed_my_tip(card.myOutcomes.map(loc.outcome).join(', ')),
            textAlign: TextAlign.center,
          )
        else if (now.isBefore(card.bettingClosesAt))
          FilledButton(
            onPressed: () => context.go('/matches'),
            child: Text(loc.feed_tip),
          ),
      ],
    );
  }
}

/// From the kickoff: the odds, and below them who tipped what.
class _Tips extends StatelessWidget {
  const _Tips(this.card);

  final FeedCard card;

  @override
  Widget build(BuildContext context) {
    final summary = _summary(AppLocalizations.of(context)!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            for (final outcome in BetOutcome.values)
              Expanded(
                child: OutcomeOdds(card: card, outcome: outcome),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final outcome in BetOutcome.values)
              OutcomeTippers(card: card, outcome: outcome),
          ],
        ),
        if (summary != null)
          Text(summary, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }

  String? _summary(AppLocalizations loc) {
    final result = card.result;
    if (result == null) return null;
    final isMine = card.myOutcomes.contains(result);
    if (card.friends.isEmpty) {
      final share = card.community?[result];
      if (share == null) return isMine ? loc.feed_hit : loc.feed_missed;
      return isMine ? loc.feed_hit_share(share) : loc.feed_missed_share(share);
    }
    final hits = card.friends
        .where((friend) => friend.outcomes.contains(result))
        .length;
    if (hits == 0) return isMine ? loc.feed_only_me : loc.feed_nobody;
    if (hits == card.friends.length && (isMine || card.myOutcomes.isEmpty)) {
      // "Everybody" about one friend would be odd.
      return hits + card.myOutcomes.length > 1 ? loc.feed_everybody : null;
    }
    return null;
  }
}
