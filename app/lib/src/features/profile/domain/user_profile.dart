import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// How the signed-in user relates to the owner of a profile.
enum ProfileRelation {
  self('self'),
  friend('friend'),
  requestSent('request_sent'),
  requestReceived('request_received'),
  none('none');

  const ProfileRelation(this.value);

  /// Name in the answer of the server.
  final String value;
}

/// A profile as the signed-in user may see it.
class UserProfile {
  const UserProfile({
    required this.profile,
    required this.relation,
    required this.isPrivate,
    required this.stats,
    this.level,
  });

  /// Parses the answer of the `get_profile` database function.
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final stats = map['stats'] as Map<String, dynamic>?;
    return UserProfile(
      profile: FriendProfile.fromMap(map),
      relation: ProfileRelation.values.firstWhere(
        (relation) => relation.value == map['relation'],
      ),
      isPrivate: map['is_private'] as bool,
      stats: stats == null ? null : TicketStats.fromMap(stats),
      level: map['level'] as int?,
    );
  }

  final FriendProfile profile;
  final ProfileRelation relation;
  final bool isPrivate;

  /// Null when the owner hides them from the viewer.
  final TicketStats? stats;

  /// From the XP. Null when the owner hides it, like the statistics.
  final int? level;
}

/// Computed on the server from settled tickets only.
class TicketStats {
  const TicketStats({
    this.settled = 0,
    this.won = 0,
    this.lost = 0,
    this.net = 0,
    this.biggestWin = 0,
    this.streak = 0,
  });

  factory TicketStats.fromMap(Map<String, dynamic> map) => TicketStats(
    settled: map['settled'] as int,
    won: map['won'] as int,
    lost: map['lost'] as int,
    net: map['net'] as int,
    biggestWin: map['biggest_win'] as int,
    streak: map['streak'] as int,
  );

  final int settled;
  final int won;
  final int lost;

  /// Payouts minus stakes.
  final int net;
  final int biggestWin;
  final int streak;

  /// Refunded tickets do not count. Null without a won or lost ticket.
  double? get hitRate => won + lost == 0 ? null : won / (won + lost);
}
