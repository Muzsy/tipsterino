import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';

/// What other users did and the user has not dealt with yet.
class News {
  const News({
    required this.messages,
    required this.conversations,
    required this.friendRequests,
    required this.challengeIds,
    required this.events,
  });

  /// Unread messages.
  final int messages;

  /// Friends with unread messages.
  final int conversations;

  /// Friend requests without an answer.
  final int friendRequests;

  /// Challenges with something new.
  final Set<String> challengeIds;

  /// Unread events of any kind, those of challenges too.
  final int events;

  /// What waits on the friends screen.
  int get friends => messages + friendRequests;

  /// Whether something waits on the screens of the profile tab.
  bool get isAny => friends > 0 || challengeIds.isNotEmpty;

  /// The unread rows of the notifications: one for each conversation.
  int get notifications => conversations + friendRequests + events;
}

/// Kept up to date. What could not be loaded counts as nothing new.
final newsProvider = Provider.autoDispose<News>((ref) {
  final messages = ref.watch(unreadMessageCountsProvider).valueOrNull;
  final requests = ref.watch(incomingFriendRequestsProvider).valueOrNull;
  final events = ref.watch(unreadEventsProvider).valueOrNull;
  return News(
    messages: (messages ?? const {}).values.fold(0, (sum, n) => sum + n),
    conversations: messages?.length ?? 0,
    friendRequests: receivedRequests(requests ?? const []).length,
    challengeIds: {for (final event in events ?? const []) ?event.challengeId},
    events: events?.length ?? 0,
  );
});

/// The provider of the pending requests also has the ones the user sent.
Iterable<Friendship> receivedRequests(List<Friendship> pending) =>
    pending.where((request) => !request.isRequester);
