import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';

import '../../domain/match_card.dart';
import '../state/match_feed_providers.dart';
import 'reaction_icon.dart';

/// Lets the user react to a friend's tip or write to the friend.
Future<void> showReactionSheet(
  BuildContext context, {
  required int fixtureId,
  required FriendTip friend,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  builder: (_) => _ReactionSheet(fixtureId: fixtureId, friend: friend),
);

class _ReactionSheet extends ConsumerStatefulWidget {
  const _ReactionSheet({required this.fixtureId, required this.friend});

  final int fixtureId;
  final FriendTip friend;

  @override
  ConsumerState<_ReactionSheet> createState() => _ReactionSheetState();
}

class _ReactionSheetState extends ConsumerState<_ReactionSheet> {
  bool _isSending = false;

  /// The same reaction again takes it back.
  Future<void> _react(TipReaction reaction) async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _isSending = true);
    String? message;
    try {
      final isDone = await ref
          .read(matchFeedRepositoryProvider)!
          .react(
            fixtureId: widget.fixtureId,
            friendId: widget.friend.profile.id,
            reaction: reaction == widget.friend.myReaction ? null : reaction,
          );
      if (!isDone) message = loc.feed_reaction_gone;
    } catch (error) {
      debugPrint('Reacting to the tip failed: $error');
      message = loc.feed_reaction_error;
    }
    container.invalidate(matchFeedProvider);
    if (mounted) navigator.pop();
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final friend = widget.friend;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            ListTile(
              leading: ProfileAvatar(profile: friend.profile),
              title: Text(friend.profile.nickname),
              subtitle: Text(friend.outcomes.map(loc.outcome).join(', ')),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final reaction in TipReaction.values)
                  IconButton(
                    isSelected: reaction == friend.myReaction,
                    style: reaction == friend.myReaction
                        ? IconButton.styleFrom(
                            side: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            ),
                          )
                        : null,
                    tooltip: ReactionIcon.label(loc, reaction),
                    onPressed: _isSending ? null : () => _react(reaction),
                    icon: ExcludeSemantics(
                      child: ReactionIcon(reaction, size: 36),
                    ),
                  ),
              ],
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.chat_outlined),
                label: Text(loc.friends_open_chat),
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.pushNamed(
                    'chat',
                    pathParameters: {'friendId': friend.profile.id},
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
