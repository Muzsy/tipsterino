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

String _sign(BetOutcome outcome) => switch (outcome) {
  BetOutcome.home => '1',
  BetOutcome.draw => 'X',
  BetOutcome.away => '2',
};

/// The odds of one outcome in one line. Without friends also the share of the
/// players who tipped it.
class OutcomeOdds extends StatelessWidget {
  const OutcomeOdds({super.key, required this.card, required this.outcome});

  final FeedCard card;
  final BetOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final palette = skin.palette;
    final textTheme = Theme.of(context).textTheme;
    final odds = card.odds[outcome];
    final share = card.community?[outcome];
    final isHit = outcome == card.result;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(
          color: isHit ? palette.success : palette.cardBorder,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(skin.style.controlRadius),
      ),
      child: Column(
        children: [
          Row(
            spacing: 4,
            children: [
              Text(_sign(outcome), style: textTheme.titleSmall),
              if (isHit)
                Icon(
                  Icons.check_circle,
                  size: 16,
                  color: palette.success,
                  semanticLabel: AppLocalizations.of(context)!.feed_result,
                ),
              if (odds != null)
                Expanded(
                  // High odds beside the tick get smaller on a narrow phone.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      AppLocalizations.of(context)!.odds(odds),
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (share != null) Text('$share%', style: textTheme.titleLarge),
        ],
      ),
    );
  }
}

/// The people who tipped one outcome, beside each other. Nothing when nobody
/// did.
class OutcomeTippers extends ConsumerStatefulWidget {
  const OutcomeTippers({super.key, required this.card, required this.outcome});

  final FeedCard card;
  final BetOutcome outcome;

  @override
  ConsumerState<OutcomeTippers> createState() => _OutcomeTippersState();
}

class _OutcomeTippersState extends ConsumerState<OutcomeTippers> {
  /// Shown before a tap on the button for the rest.
  static const _maxPeople = 4;

  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final OutcomeTippers(:card, :outcome) = widget;
    final loc = AppLocalizations.of(context)!;
    final palette = AppSkin.of(context).palette;
    final me = ref.watch(profileProvider(null)).valueOrNull?.profile;
    final people = [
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
    ];
    if (people.isEmpty) return const SizedBox.shrink();
    // A button for a single person would take the place of that person.
    final isCut = !_isOpen && people.length > _maxPeople + 1;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        SizedBox(
          width: 28,
          height: _Person.height,
          child: Center(
            child: Text(
              _sign(outcome),
              semanticsLabel: loc.outcome(outcome),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: outcome == card.result ? palette.success : palette.muted,
              ),
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 4,
            children: [
              ...isCut ? people.take(_maxPeople) : people,
              if (isCut)
                TextButton(
                  onPressed: () => setState(() => _isOpen = true),
                  child: Text(loc.feed_more_people(people.length - _maxPeople)),
                ),
            ],
          ),
        ),
      ],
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

  /// The smallest size that is easy to tap.
  static const height = 48.0;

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
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              ProfileAvatar(profile: profile, radius: 14),
              Flexible(
                child: ConstrainedBox(
                  // Two long names still fit beside each other on a phone.
                  constraints: const BoxConstraints(maxWidth: 100),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ),
              ),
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
        ),
      ),
    );
  }
}
