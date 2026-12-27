/// Where the clock of a match stands, as far as the page needs it.
enum MatchPhase {
  scheduled,
  finished,

  /// Finished with extra time or penalties; the score is of regular time.
  finishedLate,
  postponed,

  /// Will not be finished on the pitch.
  cancelled,

  /// Being played, or the result has not arrived yet.
  underWay;

  static MatchPhase of(String status, DateTime kickoffAt) => switch (status) {
    // The source is not asked during the match.
    'NS' || 'TBD' when DateTime.now().isBefore(kickoffAt) => scheduled,
    'FT' => finished,
    'AET' || 'PEN' => finishedLate,
    'PST' => postponed,
    'CANC' || 'ABD' || 'AWD' || 'WO' => cancelled,
    _ => underWay,
  };
}

enum MatchEventType {
  goal('goal'),
  ownGoal('own_goal'),
  penalty('penalty'),
  missedPenalty('missed_penalty'),
  yellowCard('yellow'),
  redCard('red'),
  substitution('substitution');

  const MatchEventType(this.code);

  final String code;
}

class MatchEvent {
  const MatchEvent({
    required this.minute,
    required this.extraMinute,
    required this.isHome,
    required this.type,
    required this.player,
    required this.otherPlayer,
  });

  /// Null for an event this version does not show.
  static MatchEvent? fromMap(Map<String, dynamic> map) {
    final type = MatchEventType.values
        .where((type) => type.code == map['type'])
        .firstOrNull;
    if (type == null) return null;
    return MatchEvent(
      minute: map['minute'] as int,
      extraMinute: map['extra'] as int?,
      isHome: map['side'] == 'home',
      type: type,
      player: map['player'] as String?,
      otherPlayer: map['other'] as String?,
    );
  }

  final int minute;
  final int? extraMinute;

  /// An own goal belongs to the team that got the goal.
  final bool isHome;
  final MatchEventType type;
  final String? player;

  /// Goal: who gave the pass. Substitution: the other player.
  final String? otherPlayer;
}

class Lineup {
  const Lineup({
    required this.formation,
    required this.coach,
    required this.starters,
    required this.substitutes,
  });

  factory Lineup.fromMap(Map<String, dynamic> map) {
    List<LineupPlayer> players(String key) => [
      for (final player in map[key] as List<dynamic>)
        LineupPlayer(
          number: (player as Map<String, dynamic>)['number'] as int?,
          name: player['name'] as String,
        ),
    ];

    return Lineup(
      formation: map['formation'] as String?,
      coach: map['coach'] as String?,
      starters: players('starters'),
      substitutes: players('substitutes'),
    );
  }

  final String? formation;
  final String? coach;
  final List<LineupPlayer> starters;
  final List<LineupPlayer> substitutes;
}

class LineupPlayer {
  const LineupPlayer({required this.number, required this.name});

  final int? number;
  final String name;
}

/// Place of a team in the league table.
class TeamPlace {
  const TeamPlace({
    required this.rank,
    required this.points,
    required this.form,
  });

  factory TeamPlace.fromMap(Map<String, dynamic> map) => TeamPlace(
    rank: map['rank'] as int,
    points: map['points'] as int,
    form: map['form'] as String? ?? '',
  );

  final int rank;
  final int points;

  /// Last results as W, D and L, the newest last.
  final String form;
}

class Absence {
  const Absence({
    required this.clubId,
    required this.player,
    required this.isDoubtful,
    required this.isSuspended,
  });

  factory Absence.fromMap(Map<String, dynamic> map) => Absence(
    clubId: map['club_id'] as int,
    player: map['player'] as String,
    isDoubtful: map['is_doubtful'] as bool,
    isSuspended: map['is_suspended'] as bool,
  );

  final int clubId;
  final String player;

  /// May still play.
  final bool isDoubtful;
  final bool isSuspended;
}

/// The two teams' value of the same thing.
typedef BothTeams<T> = ({T home, T away});

/// Everything known about a match.
class MatchDetails {
  const MatchDetails({
    required this.fixtureId,
    required this.leagueId,
    required this.leagueName,
    required this.kickoffAt,
    required this.phase,
    required this.homeTeam,
    required this.awayTeam,
    required this.score,
    required this.halftime,
    required this.places,
    required this.absences,
    required this.venue,
    required this.referee,
    required this.events,
    required this.lineups,
    required this.statistics,
  });

  /// Parses the answer of the `get_match` database function.
  factory MatchDetails.fromMap(Map<String, dynamic> map) {
    final details = map['details'] as Map<String, dynamic>? ?? const {};
    final lineups = details['lineups'] as Map<String, dynamic>?;
    final statistics = details['statistics'] as Map<String, dynamic>?;
    final absences = [
      for (final row in map['absences'] as List<dynamic>? ?? const [])
        Absence.fromMap(row as Map<String, dynamic>),
    ];

    BothTeams<int>? goals(Object? home, Object? away) =>
        home is int && away is int ? (home: home, away: away) : null;
    TeamPlace? place(String key) => switch (map[key]) {
      final Map<String, dynamic> row => TeamPlace.fromMap(row),
      _ => null,
    };
    List<Absence> absent(String key) => [
      for (final absence in absences)
        if (absence.clubId == map[key]) absence,
    ];

    final kickoffAt = DateTime.parse(map['kickoff_at'] as String);
    return MatchDetails(
      fixtureId: map['fixture_id'] as int,
      leagueId: map['league_id'] as int,
      leagueName: map['league_name'] as String,
      kickoffAt: kickoffAt,
      phase: MatchPhase.of(map['status'] as String, kickoffAt),
      homeTeam: map['home_team'] as String,
      awayTeam: map['away_team'] as String,
      score: goals(map['home_goals'], map['away_goals']),
      halftime: goals(details['halftime_home'], details['halftime_away']),
      places: (home: place('home_place'), away: place('away_place')),
      absences: (home: absent('home_club_id'), away: absent('away_club_id')),
      venue: [
        for (final key in ['venue', 'city'])
          if (details[key] case final String name) name,
      ].join(', '),
      referee: details['referee'] as String?,
      events: [
        for (final row in details['events'] as List<dynamic>? ?? const [])
          ?MatchEvent.fromMap(row as Map<String, dynamic>),
      ],
      lineups: lineups == null
          ? null
          : (
              home: Lineup.fromMap(lineups['home'] as Map<String, dynamic>),
              away: Lineup.fromMap(lineups['away'] as Map<String, dynamic>),
            ),
      statistics: statistics == null
          ? null
          : (
              home: (statistics['home'] as Map<String, dynamic>).cast(),
              away: (statistics['away'] as Map<String, dynamic>).cast(),
            ),
    );
  }

  final int fixtureId;
  final int leagueId;
  final String leagueName;
  final DateTime kickoffAt;
  final MatchPhase phase;
  final String homeTeam;
  final String awayTeam;

  /// Goals of regular time, null until the match is over.
  final BothTeams<int>? score;
  final BothTeams<int>? halftime;
  final BothTeams<TeamPlace?> places;
  final BothTeams<List<Absence>> absences;

  /// Stadium and city, or empty.
  final String venue;
  final String? referee;
  final List<MatchEvent> events;
  final BothTeams<Lineup>? lineups;

  /// By the names the server stores.
  final BothTeams<Map<String, num>>? statistics;
}
