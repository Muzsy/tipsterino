import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// How a closed week or month ended for the user. See
/// docs/core_logic/leaderboard.md.
class PeriodResult {
  const PeriodResult({
    required this.id,
    required this.isMonth,
    required this.rank,
    required this.players,
    required this.net,
    required this.won,
    required this.lost,
    required this.bestTip,
    required this.friendsWinner,
  });

  /// Null for a period that only a newer version of the app knows.
  static PeriodResult? tryParse(Map<String, dynamic> map) {
    final period = map['period'];
    if (period != 'week' && period != 'month') return null;
    final tip = map['best_tip'] as Map<String, dynamic>?;
    final outcome = BetOutcome.values.asNameMap()[tip?['outcome']];
    final winner = map['friends_winner'] as Map<String, dynamic>?;
    return PeriodResult(
      id: map['id'] as int,
      isMonth: period == 'month',
      rank: map['rank'] as int?,
      players: map['players'] as int,
      net: map['net'] as int,
      won: map['won'] as int,
      lost: map['lost'] as int,
      bestTip: tip == null || outcome == null
          ? null
          : (
              homeTeam: tip['home_team'] as String,
              awayTeam: tip['away_team'] as String,
              outcome: outcome,
              odds: (tip['odds'] as num).toDouble(),
            ),
      friendsWinner: winner == null ? null : FriendProfile.fromMap(winner),
    );
  }

  final int id;
  final bool isMonth;

  /// Null with too few tickets or a private profile.
  final int? rank;

  /// Players who had a place.
  final int players;
  final int net;
  final int won;
  final int lost;

  /// The hit with the highest odds.
  final ({String homeTeam, String awayTeam, BetOutcome outcome, double odds})?
  bestTip;

  /// The best of the friends and the user. Null if no friend played.
  final FriendProfile? friendsWinner;
}

/// How many times a player finished a week or a month on this place.
typedef Medal = ({bool isMonth, int place, int count});
