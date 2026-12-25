import 'package:flutter/foundation.dart';

import 'friend_profile.dart';
import 'friend_status.dart';

/// Result of a public profile search within the friends feature.
@immutable
class FriendSearchResult {
  const FriendSearchResult({
    required this.profile,
    this.status,
    this.isRequester = false,
  });

  final FriendProfile profile;
  final FriendStatus? status;
  final bool isRequester;

  /// True if the current user can send a friend request to this profile.
  /// Not allowed once the current user has sent a request, even if it was
  /// rejected: after a rejection only the other side can start over.
  /// A pending request of the other side is to be accepted instead.
  bool get canSendRequest =>
      status == null || (status == FriendStatus.rejected && !isRequester);

  /// True if the other user is waiting for the current user's answer.
  bool get canAccept => status == FriendStatus.pending && !isRequester;

  /// True if the current user's own request can be taken back.
  bool get canWithdraw => status == FriendStatus.pending && isRequester;

  /// True if this profile is already an accepted friend.
  bool get isFriend => status == FriendStatus.accepted;

  @override
  int get hashCode => Object.hash(profile, status, isRequester);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FriendSearchResult &&
        other.profile == profile &&
        other.status == status &&
        other.isRequester == isRequester;
  }
}
