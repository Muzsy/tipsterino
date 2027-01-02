import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';

import '../state/challenges_providers.dart';

/// First step of a new challenge: which friend.
class ChallengeFriendScreen extends ConsumerWidget {
  const ChallengeFriendScreen({
    super.key,
    this.fromSlip = false,
    this.fromTicketId,
  });

  /// Whether the tips of the bet slip are taken over.
  final bool fromSlip;

  /// Optional submitted ticket id whose still-open tips are taken over.
  final String? fromTicketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final left = ref.watch(challengesLeftProvider).valueOrNull;
    final declined = ref.watch(declinedTodayProvider).valueOrNull ?? const {};
    return Scaffold(
      appBar: AppBar(title: Text(loc.challenges_pick_friend)),
      body: left == 0
          ? MessageView(text: loc.challenges_used)
          : ref
                .watch(acceptedFriendsProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => MessageView.error(
                    text: loc.challenges_error_generic,
                    onRetry: () => ref.invalidate(acceptedFriendsProvider),
                  ),
                  data: (friends) => friends.isEmpty
                      ? MessageView(
                          scene: MessageScene.friends,
                          text: loc.challenges_no_friends,
                          actionLabel: loc.challenges_find_friends,
                          onAction: () => context.pushNamed('friends'),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (left != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(loc.challenges_left(left)),
                              ),
                            for (final friend in friends)
                              Card(
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  enabled: !declined.contains(
                                    friend.otherUserId,
                                  ),
                                  leading: ProfileAvatar(
                                    profile: friend.profile,
                                  ),
                                  title: Text(friend.profile.nickname),
                                  subtitle:
                                      declined.contains(friend.otherUserId)
                                      ? Text(loc.challenges_friend_declined)
                                      : null,
                                  trailing:
                                      declined.contains(friend.otherUserId)
                                      ? null
                                      : const Icon(Icons.chevron_right),
                                  onTap: () => context.pushNamed(
                                    'newChallengeFor',
                                    pathParameters: {
                                      'friendId': friend.otherUserId,
                                    },
                                    queryParameters: {
                                      if (fromSlip) 'from': 'slip',
                                      if (fromTicketId != null)
                                        'ticket': fromTicketId!,
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
    );
  }
}
