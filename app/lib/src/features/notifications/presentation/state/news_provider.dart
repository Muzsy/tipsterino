import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';

/// What other users did and the user has not dealt with yet.
class News {
  const News({
    required this.messages,
    required this.friendRequests,
    required this.challengeIds,
    required this.hasTeamNews,
  });

  /// Unread messages.
  final int messages;

  /// Friend requests without an answer.
  final int friendRequests;

  /// Challenges with something new.
  final Set<String> challengeIds;

  /// Whether something happened to the user's team.
  final bool hasTeamNews;

  /// What waits on the friends screen.
  int get friends => messages + friendRequests;

  int get total => friends + challengeIds.length + (hasTeamNews ? 1 : 0);
}

/// Kept up to date. What could not be loaded counts as nothing new.
final newsProvider = Provider.autoDispose<News>((ref) {
  final messages = ref.watch(unreadMessageCountsProvider).valueOrNull;
  final requests = ref.watch(incomingFriendRequestsProvider).valueOrNull;
  final events = ref.watch(unreadEventsProvider).valueOrNull;
  return News(
    messages: (messages ?? const {}).values.fold(0, (sum, n) => sum + n),
    friendRequests: receivedRequests(requests ?? const []).length,
    challengeIds: {for (final event in events ?? const []) ?event.challengeId},
    hasTeamNews: (events ?? const []).any((event) => event.isTeam),
  );
});

/// The provider of the pending requests also has the ones the user sent.
Iterable<Friendship> receivedRequests(List<Friendship> pending) =>
    pending.where((request) => !request.isRequester);
