/// The kinds of facts this version can show. The server decides which ones matter
/// now and in what order, see docs/core_logic/home_highlights.md.
enum HighlightKind {
  challengesWaiting('challenges_waiting'),
  teamScore('team_score'),
  challengesRunning('challenges_running'),
  openTips('open_tips'),
  challengeWon('challenge_won'),
  teamWon('team_won'),
  machineWon('machine_won'),
  badgeEarned('badge_earned'),
  ticketWon('ticket_won'),
  hitStreak('hit_streak'),
  questionStreak('question_streak'),
  badgeNear('badge_near'),
  levelNear('level_near'),
  bestOdds('best_odds'),
  hits('hits'),
  challengeWins('challenge_wins'),
  machineWins('machine_wins'),
  badges('badges'),
  doMachine('do_machine'),
  doFriend('do_friend'),
  doChallenge('do_challenge'),
  doTip('do_tip'),
  doTask('do_task');

  const HighlightKind(this.value);

  final String value;
}

/// One fact on the profile card of the home screen.
class HomeHighlight {
  const HomeHighlight(
    this.kind, {
    this.value = 0,
    this.other = 0,
    this.code,
    this.id,
  });

  /// Null for a kind that a newer server sends.
  static HomeHighlight? tryParse(Map<String, dynamic> map) {
    final kind = HighlightKind.values
        .where((kind) => kind.value == map['kind'])
        .firstOrNull;
    if (kind == null) return null;
    return HomeHighlight(
      kind,
      value: map['value'] as num? ?? 0,
      other: map['other'] as num? ?? 0,
      code: map['code'] as String?,
      id: map['id'] as String?,
    );
  }

  static const shownCount = 3;

  /// The first ones that this version knows, from the answer of the
  /// `get_home_highlights` database function.
  static List<HomeHighlight> listFrom(List<dynamic> rows) => [
    for (final row in rows.cast<Map<String, dynamic>>()) ?tryParse(row),
  ].take(shownCount).toList();

  final HighlightKind kind;
  final num value;

  /// The points of the other team, or the level that is close.
  final num other;

  /// Where the open tips are.
  final String? code;

  /// Of the challenge or the ticket.
  final String? id;
}
