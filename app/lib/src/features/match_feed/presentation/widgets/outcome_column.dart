import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/match_card.dart';
import 'reaction_icon.dart';
import 'reaction_sheet.dart';

/// One outcome of a started match, with the people who tipped it.
class OutcomeColumn extends ConsumerWidget {
  const OutcomeColumn({super.key, required this.card, required this.outcome});

  final FeedCard card;
  final BetOutcome outcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final palette = skin.palette;
    final textTheme = Theme.of(context).textTheme;
    final odds = card.odds[outcome];
    final share = card.community?[outcome];
    final isHit = outcome == card.result;
    final me = ref.watch(profileProvider(null)).valueOrNull?.profile;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: isHit ? palette.success : palette.cardBorder,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(skin.style.controlRadius),
      ),
      child: Column(
        spacing: 4,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              spacing: 4,
              children: [
                Text(switch (outcome) {
                  BetOutcome.home => '1',
                  BetOutcome.draw => 'X',
                  BetOutcome.away => '2',
                }, style: textTheme.titleSmall),
                if (isHit)
                  Icon(
                    Icons.check_circle,
                    size: 16,
                    color: palette.success,
                    semanticLabel: loc.feed_result,
                  ),
                const Spacer(),
                if (odds != null)
                  Text(
                    loc.odds(odds),
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
              ],
            ),
          ),
          if (share != null) Text('$share%', style: textTheme.titleLarge),
          if (card.myOutcomes.contains(outcome))
            _Person(
              profile: me ?? const FriendProfile(id: '', nickname: ''),
              name: loc.challenges_you,
              reactions: card.myReactions,
            ),
          for (final friend in card.friends)
            if (friend.outcomes.contains(outcome))
              _Person(
                profile: friend.profile,
                name: friend.profile.nickname,
                reactions: friend.reactions,
                onTap: () => showReactionSheet(
                  context,
                  fixtureId: card.fixtureId,
                  friend: friend,
                ),
              ),
        ],
      ),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person({
    required this.profile,
    required this.name,
    required this.reactions,
    this.onTap,
  });

  final FriendProfile profile;
  final String name;
  final Map<TipReaction, int> reactions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          spacing: 2,
          children: [
            ProfileAvatar(profile: profile),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
            if (reactions.isNotEmpty)
              Wrap(
                spacing: 6,
                children: [
                  for (final MapEntry(key: reaction, value: count)
                      in reactions.entries)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        ReactionIcon(reaction, size: 16),
                        Text('$count', style: textTheme.bodySmall),
                      ],
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
