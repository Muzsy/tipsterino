/// The badges this version knows. The server decides what they take.
enum BadgeCode {
  firstHit('first_hit'),
  hits25('hits_25'),
  hits100('hits_100'),
  longOdds('long_odds'),
  goalFeast('goal_feast'),
  comeback('comeback'),
  tasks10('tasks_10'),
  tasks50('tasks_50'),
  streak3('streak_3'),
  streak7('streak_7'),
  streak15('streak_15'),
  challengeWins5('challenge_wins_5');

  const BadgeCode(this.value);

  final String value;

  /// Null for a badge that a newer server gives.
  static BadgeCode? tryParse(String? value) =>
      values.where((code) => code.value == value).firstOrNull;
}

/// A badge on the profile of a user, earned or not.
class UserBadge {
  const UserBadge({
    required this.code,
    required this.threshold,
    required this.progress,
    required this.xp,
    required this.earnedAt,
  });

  /// Parses the answer of the `get_badges` database function. See
  /// docs/core_logic/badges.md.
  static List<UserBadge> listFrom(List<dynamic> rows) => [
    for (final row in rows.cast<Map<String, dynamic>>())
      if (BadgeCode.tryParse(row['code'] as String) case final code?)
        UserBadge(
          code: code,
          threshold: row['threshold'] as int,
          progress: row['progress'] as int,
          xp: row['xp'] as int,
          earnedAt: DateTime.tryParse(row['earned_at'] as String? ?? ''),
        ),
  ];

  final BadgeCode code;
  final int threshold;
  final int progress;
  final int xp;

  /// Null until the user earns it.
  final DateTime? earnedAt;

  bool get isEarned => earnedAt != null;
}
