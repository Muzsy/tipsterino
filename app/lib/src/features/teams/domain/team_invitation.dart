import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// A team that the user is invited to and has not answered yet.
class TeamInvitation {
  const TeamInvitation({
    required this.id,
    required this.inviter,
    required this.teamName,
    required this.memberCount,
    required this.maxMembers,
    required this.createdAt,
  });

  factory TeamInvitation.fromMap(Map<String, dynamic> map) => TeamInvitation(
    id: map['id'] as String,
    inviter: _profile(map),
    teamName: map['team_name'] as String,
    memberCount: map['member_count'] as int,
    maxMembers: map['max_members'] as int,
    createdAt: DateTime.parse(map['created_at'] as String),
  );

  final String id;
  final FriendProfile inviter;
  final String teamName;
  final int memberCount;
  final int maxMembers;
  final DateTime createdAt;
}

/// How a player stands with the team of the user. The names are what the server
/// sends.
enum TeamInviteeState {
  free,

  /// Also after a refusal, which is not told.
  invited,
  member,
  unavailable,
}

/// A friend or a player found by name, who may be invited into the team.
class TeamInvitee {
  const TeamInvitee({required this.profile, required this.state});

  factory TeamInvitee.fromMap(Map<String, dynamic> map) => TeamInvitee(
    profile: _profile(map),
    state:
        TeamInviteeState.values.asNameMap()[map['state']] ??
        TeamInviteeState.unavailable,
  );

  final FriendProfile profile;
  final TeamInviteeState state;
}

FriendProfile _profile(Map<String, dynamic> map) => FriendProfile(
  id: map['user_id'] as String,
  nickname: map['nickname'] as String,
  avatarKey: map['avatar_key'] as String?,
);
