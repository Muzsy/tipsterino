import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// The names are what the server expects.
enum LeaderboardPeriod { week, month, all }

enum LeaderboardScope { everyone, friends }

typedef LeaderboardQuery = ({LeaderboardPeriod period, LeaderboardScope scope});

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.profile,
    required this.net,
    required this.won,
    required this.lost,
  });

  factory LeaderboardEntry.fromMap(Map<String, dynamic> map) =>
      LeaderboardEntry(
        rank: map['rank'] as int?,
        profile: FriendProfile(
          id: map['user_id'] as String,
          nickname: map['nickname'] as String,
          avatarKey: map['avatar_key'] as String?,
        ),
        net: map['net'] as int,
        won: map['won'] as int,
        lost: map['lost'] as int,
      );

  /// Null while there are too few settled tickets.
  final int? rank;
  final FriendProfile profile;

  /// Winnings minus stakes, in TippCoin.
  final int net;
  final int won;
  final int lost;

  int get tickets => won + lost;
  double? get hitRate => tickets == 0 ? null : won / tickets;
}

/// Answer of the `get_leaderboard` database function. See
/// docs/core_logic/leaderboard.md.
class Leaderboard {
  const Leaderboard({
    required this.endsAt,
    required this.minTickets,
    required this.entries,
    required this.me,
  });

  factory Leaderboard.fromMap(Map<String, dynamic> map) {
    final endsAt = map['ends_at'] as String?;
    final me = map['me'] as Map<String, dynamic>?;
    return Leaderboard(
      endsAt: endsAt == null ? null : DateTime.parse(endsAt),
      minTickets: map['min_tickets'] as int,
      entries: [
        for (final entry in map['entries'] as List<dynamic>)
          LeaderboardEntry.fromMap(entry as Map<String, dynamic>),
      ],
      me: me == null ? null : LeaderboardEntry.fromMap(me),
    );
  }

  /// Null for the overall list.
  final DateTime? endsAt;

  /// Settled tickets needed for a place.
  final int minTickets;

  /// The first 100, by place.
  final List<LeaderboardEntry> entries;

  /// The user's own row, wherever it is. Null for guests.
  final LeaderboardEntry? me;

  /// Whether the own row has to be shown apart from [shown].
  bool isMeOutside(List<LeaderboardEntry> shown) {
    final me = this.me;
    return me != null && !shown.any((entry) => isMe(entry));
  }

  bool isMe(LeaderboardEntry entry) => entry.profile.id == me?.profile.id;
}
