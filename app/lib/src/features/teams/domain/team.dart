import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import 'package:tipsterino/src/features/shop/domain/shop.dart';

import 'team_match.dart';

/// The team of the user. See docs/core_logic/teams.md.
class Team {
  const Team({
    required this.id,
    required this.name,
    required this.crest,
    required this.isCaptain,
    required this.maxMembers,
    required this.members,
    required this.record,
    required this.latestResults,
  });

  factory Team.fromMap(Map<String, dynamic> map) {
    final record = map['record'] as Map<String, dynamic>;
    return Team(
      id: map['id'] as String,
      name: map['name'] as String,
      crest: ShopProduct.tryParse(map['crest']),
      isCaptain: map['is_captain'] as bool,
      maxMembers: map['max_members'] as int,
      members: [
        for (final member in map['members'] as List<dynamic>)
          TeamMember.fromMap(member as Map<String, dynamic>),
      ],
      record: (
        won: record['won'] as int,
        draw: record['draw'] as int,
        lost: record['lost'] as int,
      ),
      latestResults: [
        for (final result in record['latest'] as List<dynamic>)
          TeamResult.values.byName(result as String),
      ],
    );
  }

  final String id;
  final String name;

  /// Null for the plain one.
  final ShopProduct? crest;

  /// Whether the user is the captain.
  final bool isCaptain;
  final int maxMembers;
  final List<TeamMember> members;
  final ({int won, int draw, int lost}) record;

  /// Of the last weeks, newest first.
  final List<TeamResult> latestResults;

  int get freePlaces => maxMembers - members.length;
}

class TeamMember {
  const TeamMember({
    required this.id,
    required this.profile,
    required this.isMe,
    required this.isCaptain,
    required this.isResting,
  });

  factory TeamMember.fromMap(Map<String, dynamic> map) => TeamMember(
    id: map['member_id'] as String,
    profile: teamProfileFromMap(map),
    isMe: map['is_me'] as bool,
    isCaptain: map['is_captain'] as bool,
    isResting: map['is_resting'] as bool,
  );

  /// Of the membership, not of the user.
  final String id;

  /// Null in a blocked pair with the user.
  final FriendProfile? profile;
  final bool isMe;
  final bool isCaptain;

  /// Has not played for a while.
  final bool isResting;
}

/// Null when the server hides who it is.
FriendProfile? teamProfileFromMap(Map<String, dynamic> map) {
  final nickname = map['nickname'] as String?;
  return nickname == null
      ? null
      : FriendProfile(
          id: map['user_id'] as String? ?? '',
          nickname: nickname,
          avatarKey: map['avatar_key'] as String?,
        );
}
