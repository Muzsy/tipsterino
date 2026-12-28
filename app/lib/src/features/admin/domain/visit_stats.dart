/// How many players come back and which games they use.
class VisitStats {
  const VisitStats({
    required this.active,
    required this.weeks,
    required this.games,
  });

  /// Parses the answer of `staff_visit_stats`.
  factory VisitStats.fromMap(Map<String, dynamic> map) => VisitStats(
    active: map['active'] as int,
    weeks: [
      for (final week in map['weeks'] as List<dynamic>)
        RegistrationWeek.fromMap(week as Map<String, dynamic>),
    ],
    games: [
      for (final game
          in (map['games'] as List<dynamic>).cast<Map<String, dynamic>>())
        (code: game['code'] as String, players: game['players'] as int),
    ],
  );

  /// Players of the last seven days.
  final int active;

  /// Latest first.
  final List<RegistrationWeek> weeks;

  /// Players of the last seven days in each game, the most used first.
  final List<({String code, int players})> games;
}

/// Those who registered in the same week.
class RegistrationWeek {
  const RegistrationWeek({
    required this.week,
    required this.registered,
    this.nextDay,
    this.weekAfter,
    this.month,
  });

  factory RegistrationWeek.fromMap(Map<String, dynamic> map) {
    double? share(String key) {
      final value = map[key] as Map<String, dynamic>?;
      return value == null
          ? null
          : (value['returned'] as int) / (value['players'] as int);
    }

    return RegistrationWeek(
      week: DateTime.parse(map['week'] as String),
      registered: map['registered'] as int,
      nextDay: share('day'),
      weekAfter: share('week_after'),
      month: share('month'),
    );
  }

  /// The Monday.
  final DateTime week;
  final int registered;

  /// The share of those who came back. Null while it is too early to tell.
  final double? nextDay;
  final double? weekAfter;
  final double? month;
}
