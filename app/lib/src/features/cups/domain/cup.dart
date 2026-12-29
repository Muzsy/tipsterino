import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/teams/domain/team.dart';
import 'package:tipsterino/src/features/teams/domain/team_match.dart';

/// The shapes of the trophy, in the order of the numbers the server uses.
enum CupTrophy {
  classic,
  ball,
  stars,
  mug;

  /// The classic one for a shape of a newer server.
  static CupTrophy parse(Object? number) =>
      values.where((value) => value.number == number).firstOrNull ?? classic;

  int get number => index + 1;
}

/// How often the players tip. The names are what the server sends.
enum CupRhythm {
  week([2, 4, 6]),
  day([5, 7, 14]);

  const CupRhythm(this.lengths);

  /// How many rounds a cup can have.
  final List<int> lengths;
}

/// A cup of friends as one of its players, or somebody invited, sees it. See
/// docs/core_logic/cups.md.
class Cup {
  Cup.fromMap(Map<String, dynamic> map)
    : id = map['id'] as String,
      name = map['name'] as String,
      trophy = CupTrophy.parse(map['trophy']),
      edition = map['edition'] as int,
      rhythm = map['rhythm'] == 'day' ? CupRhythm.day : CupRhythm.week,
      length = map['length'] as int,
      createdAt = DateTime.parse(map['created_at'] as String),
      closedAt = DateTime.tryParse(map['closed_at'] as String? ?? ''),
      isOrganiser = map['is_organiser'] as bool,
      organiser = switch (map['organiser']) {
        final Map<String, dynamic> profile => teamProfileFromMap(profile),
        _ => null,
      },
      hasJoined = map['has_joined'] as bool,
      isJoinable = map['is_joinable'] as bool,
      minPlayers = map['min_players'] as int,
      maxPlayers = map['max_players'] as int,
      matchesPerRound = map['matches_per_round'] as int,
      code = map['code'] as String?,
      hasNext = map['has_next'] as bool,
      players = [
        for (final player in map['players'] as List<dynamic>)
          CupPlayer.fromMap(player as Map<String, dynamic>),
      ],
      invited = [
        for (final profile in map['invited'] as List<dynamic>)
          ?teamProfileFromMap(profile as Map<String, dynamic>),
      ],
      rounds = [
        for (final round in map['rounds'] as List<dynamic>)
          CupRound.fromMap(round as Map<String, dynamic>),
      ],
      history = [
        for (final edition
            in (map['history'] as List<dynamic>).cast<Map<String, dynamic>>())
          (
            edition: edition['edition'] as int,
            winners: (edition['winners'] as List<dynamic>).cast<String>(),
          ),
      ];

  final String id;
  final String name;
  final CupTrophy trophy;

  /// 1 for the first one with this name.
  final int edition;
  final CupRhythm rhythm;

  /// Number of rounds.
  final int length;
  final DateTime createdAt;

  /// Null until the last round is over.
  final DateTime? closedAt;
  final bool isOrganiser;

  /// Null once they left, and in a blocked pair with the user.
  final FriendProfile? organiser;

  /// False for somebody who is only invited.
  final bool hasJoined;

  /// Whether new players can still come.
  final bool isJoinable;

  /// The first round opens with this many.
  final int minPlayers;
  final int maxPlayers;
  final int matchesPerRound;

  /// Of the invite link. Only for the organiser, until the end.
  final String? code;

  /// Whether the next edition was started already.
  final bool hasNext;

  /// The best first.
  final List<CupPlayer> players;

  /// Who has not joined. Only for the organiser.
  final List<FriendProfile> invited;

  /// Those opened so far, in order.
  final List<CupRound> rounds;

  /// The finished editions up to this one, the latest first.
  final List<({int edition, List<String> winners})> history;

  bool get isFinished => closedAt != null;

  int get freePlaces => maxPlayers - players.length;

  /// How many more players the first round needs.
  int get missingPlayers => rounds.isEmpty && players.length < minPlayers
      ? minPlayers - players.length
      : 0;

  List<CupPlayer> get winners =>
      players.where((player) => player.isWinner).toList();

  /// The rounds that can be tipped, the first to close first.
  Iterable<CupRound> openRoundsAt(DateTime now) =>
      rounds.where((round) => round.isOpenAt(now));

  /// The round the user has to tip in. Null when there is none.
  CupRound? waitingRoundAt(DateTime now) => hasJoined
      ? openRoundsAt(now).where((round) => !round.hasTipped).firstOrNull
      : null;

  int get finishedRounds => rounds.where((round) => round.isFinished).length;
}

class CupPlayer {
  CupPlayer.fromMap(Map<String, dynamic> map)
    : profile = teamProfileFromMap(map),
      isMe = map['is_me'] as bool,
      points = (map['points'] as num).toDouble(),
      hits = map['hits'] as int,
      place = map['place'] as int,
      isWinner = map['is_winner'] as bool;

  /// Null in a blocked pair with the user.
  final FriendProfile? profile;
  final bool isMe;
  final double points;
  final int hits;
  final int place;
  final bool isWinner;
}

/// A week or a day of the cup, from the side of the user.
class CupRound {
  CupRound.fromMap(Map<String, dynamic> map)
    : id = map['id'] as String,
      number = map['number'] as int,
      closesAt = DateTime.parse(map['closes_at'] as String),
      isFinished = map['closed_at'] != null,
      hasTipped = map['has_tipped'] as bool,
      points = (map['points'] as num?)?.toDouble(),
      isDropped = map['is_dropped'] as bool;

  final String id;
  final int number;

  /// Tips can be given and changed until then.
  final DateTime closesAt;
  final bool isFinished;
  final bool hasTipped;

  /// Null while tips can be given.
  final double? points;

  /// The weakest round, which does not count.
  final bool isDropped;

  bool isOpenAt(DateTime now) => !isFinished && now.isBefore(closesAt);
}

/// A round with its matches.
class CupRoundTips {
  CupRoundTips.fromMap(Map<String, dynamic> map)
    : id = map['round_id'] as String,
      number = map['number'] as int,
      closesAt = DateTime.parse(map['closes_at'] as String),
      isFinished = map['closed_at'] != null,
      tippers = map['tippers'] as int,
      fixtures = [
        for (final match in map['matches'] as List<dynamic>)
          TeamFixture.fromMap(match as Map<String, dynamic>),
      ];

  final String id;
  final int number;
  final DateTime closesAt;
  final bool isFinished;

  /// How many of the players tipped so far.
  final int tippers;
  final List<TeamFixture> fixtures;

  bool isOpenAt(DateTime now) => !isFinished && now.isBefore(closesAt);
}
