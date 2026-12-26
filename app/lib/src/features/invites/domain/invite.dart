import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// What became of an invite that a member opened. The names are what the server
/// sends, except for the underscore.
enum RedeemResult {
  requested,
  exists,
  self,
  invalid,
  rateLimited;

  /// Null for an answer of a newer server.
  static RedeemResult? parse(String status) => switch (status) {
    'rate_limited' => rateLimited,
    _ => values.where((value) => value.name == status).firstOrNull,
  };
}

/// The inviter as the page of the link shows them. The id stays on the server.
FriendProfile inviterFromMap(Map<String, dynamic> map) => FriendProfile(
  id: '',
  nickname: map['nickname'] as String,
  avatarKey: map['avatar_key'] as String?,
);
