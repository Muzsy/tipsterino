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

/// What the page of an invite link shows.
class Invite {
  const Invite({required this.inviter, this.team});

  factory Invite.fromMap(Map<String, dynamic> map) => Invite(
    // The id stays on the server.
    inviter: FriendProfile(
      id: '',
      nickname: map['nickname'] as String,
      avatarKey: map['avatar_key'] as String?,
    ),
    team: map['kind'] == 'team'
        ? (
            name: map['team_name'] as String,
            members: map['member_count'] as int,
            maxMembers: map['max_members'] as int,
          )
        : null,
  );

  final FriendProfile inviter;

  /// The team it leads into. Null for the invite of a friend.
  final ({String name, int members, int maxMembers})? team;
}
