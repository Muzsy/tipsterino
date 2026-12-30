import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';

import '../data/friends_repository.dart';
import '../domain/friendship.dart';

/// Provides the [FriendsRepository] using Tipsterino's [supabaseConfigProvider].
///
/// Do NOT use the global `Supabase.instance.client` singleton.
final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  return FriendsRepository(config);
});

/// Stream of accepted [Friendship] list for the current authenticated user.
///
/// The stream is empty if the current user is not authenticated.
/// Uses `autoDispose` so the subscription is cleaned up when the screen
/// is disposed.
final acceptedFriendsProvider = StreamProvider.autoDispose<List<Friendship>>((
  ref,
) {
  // The subscription goes on while the page is closed, so there is nothing to
  // load again unless it broke.
  var isBroken = false;
  ref.keepBetweenPages(
    onReturn: () {
      if (isBroken) ref.invalidateSelf();
    },
  );
  final authState = ref.watch(authNotifierProvider);
  final currentUserId = authState.session?.user.id;

  if (currentUserId == null || currentUserId.isEmpty) {
    return Stream.value(const <Friendship>[]);
  }

  final repository = ref.watch(friendsRepositoryProvider);
  return repository.watchAcceptedFriends(currentUserId).handleError((
    Object error,
    StackTrace stackTrace,
  ) {
    isBroken = true;
    Error.throwWithStackTrace(error, stackTrace);
  });
});

/// Stream of incoming pending friend [Friendship] requests.
///
/// Only records where the current user is the ADDRESSEE (isRequester == false).
/// Uses `autoDispose`.
final incomingFriendRequestsProvider =
    StreamProvider.autoDispose<List<Friendship>>((ref) {
      final authState = ref.watch(authNotifierProvider);
      final currentUserId = authState.session?.user.id;

      if (currentUserId == null || currentUserId.isEmpty) {
        return Stream.value(const <Friendship>[]);
      }

      final repository = ref.watch(friendsRepositoryProvider);
      return repository.watchPendingRequests(currentUserId);
    });

/// Public profile of a user, null when it cannot be seen.
final publicProfileProvider = FutureProvider.autoDispose
    .family<FriendProfile?, String>((ref, userId) {
      ref.watch(currentUserIdProvider);
      return ref.watch(friendsRepositoryProvider).fetchProfile(userId);
    });

/// The players found for a search text of at least two characters.
final friendSearchResultsProvider = FutureProvider.autoDispose
    .family<List<FriendSearchResult>, String>((ref, search) async {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return const [];
      return ref
          .watch(friendsRepositoryProvider)
          .searchProfiles(search, userId);
    });
