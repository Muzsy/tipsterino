import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/chat/providers/chat_providers.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/friends/providers/friends_providers.dart';
import 'package:tipsterino/src/features/teams/teams.dart';

/// What other users did and the user has not dealt with yet.
class News {
  const News({
    required this.messages,
    required this.conversations,
    required this.friendRequests,
    required this.challengeIds,
    required this.penaltyIds,
    required this.moreLessIds,
    required this.cardBattleIds,
    this.footballQuizIds = const {},
    required this.hasTeamNews,
    required this.teamMessages,
    required this.teamInvitations,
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

  /// Penalty duels with something new.
  final Set<String> penaltyIds;

  /// Quizzes of piles with something new.
  final Set<String> moreLessIds;

  /// Games of football cards with something new.
  final Set<String> cardBattleIds;

  final Set<String> footballQuizIds;

  /// Whether something happened to the user's team.
  final bool hasTeamNews;

  /// Unread messages in the team chat.
  final int teamMessages;

  /// Teams that wait for the user's answer.
  final int teamInvitations;

  /// Unread events of any kind, those of challenges too.
  final int events;

  /// What waits on the friends screen.
  int get friends => messages + friendRequests;

  /// What waits on the team screen.
  int get team => teamMessages + teamInvitations + (hasTeamNews ? 1 : 0);

  /// Whether something waits in a game or in the team.
  bool get hasGames =>
      challengeIds.isNotEmpty ||
      penaltyIds.isNotEmpty ||
      moreLessIds.isNotEmpty ||
      cardBattleIds.isNotEmpty ||
      footballQuizIds.isNotEmpty ||
      team > 0;

  /// The unread rows of the notifications: one for each conversation.
  int get notifications =>
      conversations +
      friendRequests +
      teamInvitations +
      events +
      (teamMessages > 0 ? 1 : 0);
}

/// Kept up to date. What could not be loaded counts as nothing new.
final newsProvider = Provider.autoDispose<News>((ref) {
  final messages = ref.watch(unreadMessageCountsProvider).valueOrNull;
  final requests = ref.watch(incomingFriendRequestsProvider).valueOrNull;
  final events = ref.watch(unreadEventsProvider).valueOrNull;
  final teamMessages = ref.watch(unreadTeamMessagesProvider).valueOrNull;
  final invitations = ref.watch(teamInvitationsProvider).valueOrNull;
  return News(
    teamInvitations: invitations?.length ?? 0,
    teamMessages: teamMessages ?? 0,
    messages: (messages ?? const {}).values.fold(0, (sum, n) => sum + n),
    conversations: messages?.length ?? 0,
    friendRequests: receivedRequests(requests ?? const []).length,
    challengeIds: {for (final event in events ?? const []) ?event.challengeId},
    penaltyIds: {for (final event in events ?? const []) ?event.penaltyId},
    moreLessIds: {for (final event in events ?? const []) ?event.moreLessId},
    footballQuizIds: {
      for (final event in events ?? const []) ?event.footballQuizId,
    },
    cardBattleIds: {
      for (final event in events ?? const []) ?event.cardBattleId,
    },
    hasTeamNews: (events ?? const []).any((event) => event.isTeam),
    events: (events ?? const []).where((event) => event.isKnown).length,
  );
});

/// The provider of the pending requests also has the ones the user sent.
Iterable<Friendship> receivedRequests(List<Friendship> pending) =>
    pending.where((request) => !request.isRequester);
