import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/match_questions/domain/match_question.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';

import 'team.dart';

enum TeamResult { won, lost, draw }

enum TeamOpponentKind {
  /// Another team.
  team,

  /// The average of everybody in the other teams.
  field,

  /// Always the lowest odds.
  favourites;

  /// Everything a newer server may add is somebody other than a team.
  static TeamOpponentKind parse(String? name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => TeamOpponentKind.field,
  );
}

/// The two sides of a weekly match of the user's team.
class TeamMatchScore {
  TeamMatchScore.fromMap(Map<String, dynamic> map)
    : roundId = map['round_id'] as String,
      myPoints = (map['my_points'] as num).toDouble(),
      theirPoints = (map['their_points'] as num?)?.toDouble() ?? 0,
      opponentKind = TeamOpponentKind.parse(map['opponent_kind'] as String?),
      opponentName = map['opponent_name'] as String?,
      opponentCrest = ShopProduct.tryParse(map['opponent_crest']),
      result = TeamResult.values.asNameMap()[map['result']],
      closedAt = DateTime.tryParse(map['closed_at'] as String? ?? '');

  final String roundId;
  final double myPoints;
  final double theirPoints;
  final TeamOpponentKind opponentKind;

  /// Null without another team, and for a team that ended.
  final String? opponentName;

  /// Null for the plain one, and without another team.
  final ShopProduct? opponentCrest;

  /// Null until the match is over.
  final TeamResult? result;
  final DateTime? closedAt;
}

/// The weekly match with everything its members may see.
class TeamMatch extends TeamMatchScore {
  TeamMatch.fromMap(super.map)
    : closesAt = DateTime.parse(map['closes_at'] as String),
      canTip = map['can_tip'] as bool,
      winXp = map['win_xp'] as int,
      minTippers = map['min_tippers'] as int,
      players = [
        for (final player in map['players'] as List<dynamic>)
          TeamPlayer.fromMap(player as Map<String, dynamic>),
      ],
      fixtures = [
        for (final match in map['matches'] as List<dynamic>)
          TeamFixture.fromMap(match as Map<String, dynamic>),
      ],
      questions = MatchQuestion.listFrom(map['questions'] as List<dynamic>?),
      super.fromMap();

  /// Tips can be given and changed until then.
  final DateTime closesAt;

  /// False too for somebody who came from another team this week.
  final bool canTip;
  final int winXp;

  /// The points of a team are divided by at least this many.
  final int minTippers;

  /// The members and whoever tipped before leaving, the most points first.
  final List<TeamPlayer> players;
  final List<TeamFixture> fixtures;
  final List<MatchQuestion> questions;

  bool isOpenAt(DateTime now) => result == null && now.isBefore(closesAt);

  bool canTipAt(DateTime now) => canTip && isOpenAt(now);

  bool get iTipped => players.any((player) => player.isMe && player.hasTipped);

  int get tippers => players.where((player) => player.hasTipped).length;

  int get undecided =>
      fixtures.where((fixture) => !fixture.match.isDecided).length;
}

class TeamPlayer {
  const TeamPlayer({
    required this.profile,
    required this.isMe,
    required this.hasTipped,
    required this.points,
    required this.hits,
  });

  factory TeamPlayer.fromMap(Map<String, dynamic> map) => TeamPlayer(
    profile: teamProfileFromMap(map),
    isMe: map['is_me'] as bool,
    hasTipped: map['has_tipped'] as bool,
    points: (map['points'] as num?)?.toDouble() ?? 0,
    hits: map['hits'] as int? ?? 0,
  );

  /// Null in a blocked pair with the user.
  final FriendProfile? profile;
  final bool isMe;
  final bool hasTipped;
  final double points;
  final int hits;
}

class TeamFixture {
  const TeamFixture({required this.match, required this.tips});

  factory TeamFixture.fromMap(Map<String, dynamic> map) => TeamFixture(
    match: ChallengeMatch.fromMap(map),
    tips: map['tips'] == null
        ? null
        : [
            for (final tip
                in (map['tips'] as List<dynamic>).cast<Map<String, dynamic>>())
              // One that only a newer version of the app knows is left out.
              if (BetOutcome.values.asNameMap()[tip['outcome']]
                  case final outcome?)
                (nickname: tip['nickname'] as String?, outcome: outcome),
          ],
  );

  /// The match with the user's own tip, the same as in a challenge.
  final ChallengeMatch match;

  /// Of the others in the team. Null until the kickoff.
  final List<({String? nickname, BetOutcome outcome})>? tips;
}
