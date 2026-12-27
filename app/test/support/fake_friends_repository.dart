import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/friends/data/friends_repository.dart';
import 'package:tipsterino/src/features/friends/domain/friend_operation_exception.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';

/// Players that can be found by the start of their name. Requests are kept.
class FakeFriendsRepository extends FriendsRepository {
  FakeFriendsRepository(this.players)
    : super(const SupabaseConfiguration(isConfigured: false));

  final List<FriendSearchResult> players;
  final searches = <String>[];
  bool isLimited = false;

  @override
  Future<List<FriendSearchResult>> searchProfiles(
    String query,
    String currentUserId,
  ) async {
    searches.add(query);
    if (isLimited) throw const FriendOperationException('search_limited');
    return [
      for (final player in players)
        if (player.profile.nickname.startsWith(query)) player,
    ];
  }

  @override
  Future<void> sendFriendRequest({
    required String currentUserId,
    required String targetUserId,
  }) async {
    final index = players.indexWhere((p) => p.profile.id == targetUserId);
    players[index] = FriendSearchResult(
      profile: players[index].profile,
      status: FriendStatus.pending,
      isRequester: true,
    );
  }
}
