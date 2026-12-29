/// A run of the last matches that is worth a sentence.
enum TeamRun {
  allWon,
  fourWon,
  unbeaten,
  allLost,
  fourLost,
  winless;

  static const _length = 5;

  /// Of [form], the results as W, D and L, the newest last. Null when there are
  /// too few matches or nothing stands out.
  static TeamRun? of(String form) {
    if (form.length < _length) return null;
    final last = form.substring(form.length - _length).split('');
    final won = last.where((result) => result == 'W').length;
    final lost = last.where((result) => result == 'L').length;
    if (won == _length) return allWon;
    if (lost == _length) return allLost;
    if (won == _length - 1) return fourWon;
    if (lost == _length - 1) return fourLost;
    if (lost == 0) return unbeaten;
    if (won == 0) return winless;
    return null;
  }
}

/// What is known about one team before a match.
class TeamHint {
  const TeamHint({this.rank, this.group, this.form = '', this.absent = 0});

  factory TeamHint.fromMap(Map<String, dynamic> map) => TeamHint(
    rank: map['rank'] as int?,
    group: map['group'] as String?,
    form: map['form'] as String? ?? '',
    absent: map['absent'] as int,
  );

  final int? rank;

  /// Of the table. Places compare only in the same one.
  final String? group;
  final String form;

  /// How many players surely miss the match.
  final int absent;
}

/// How the user's own tips went.
class OwnTipPast {
  const OwnTipPast({
    required this.tips,
    required this.hits,
    required this.isHome,
  });

  final int tips;
  final int hits;

  /// Which team they were on. Null: they are all tips in the league.
  final bool? isHome;
}

/// One short fact of the tip helper. It never says what to tip.
sealed class TipFact {
  const TipFact({required this.isHome});

  /// Which team it is about, null when neither.
  final bool? isHome;
}

class PlaceFact extends TipFact {
  const PlaceFact({
    required bool super.isHome,
    required this.rank,
    required this.otherRank,
  });

  final int rank;
  final int otherRank;
}

class RunFact extends TipFact {
  const RunFact({required bool super.isHome, required this.run});

  final TeamRun run;
}

class AbsenceFact extends TipFact {
  const AbsenceFact({required bool super.isHome, required this.count});

  final int count;
}

class OwnPastFact extends TipFact {
  OwnPastFact(this.past) : super(isHome: past.isHome);

  final OwnTipPast past;
}

class TipHint {
  const TipHint({
    required this.fixtureId,
    required this.home,
    required this.away,
    this.own,
  });

  /// Parses an item of the answer of the `get_tip_hints` database function.
  factory TipHint.fromMap(Map<String, dynamic> map) => TipHint(
    fixtureId: map['fixture_id'] as int,
    home: TeamHint.fromMap(map['home'] as Map<String, dynamic>),
    away: TeamHint.fromMap(map['away'] as Map<String, dynamic>),
    own: switch (map['own']) {
      final Map<String, dynamic> own => OwnTipPast(
        tips: own['tips'] as int,
        hits: own['hits'] as int,
        isHome: switch (own['side']) {
          'home' => true,
          'away' => false,
          _ => null,
        },
      ),
      _ => null,
    },
  );

  final int fixtureId;
  final TeamHint home;
  final TeamHint away;
  final OwnTipPast? own;

  static const _maxMatchFacts = 2;

  /// Places closer than this say nothing.
  static const _minRankGap = 3;

  /// At most two about the match, then the own past.
  List<TipFact> get facts => [
    ...[?_place, ?_absences, ?_run].take(_maxMatchFacts),
    if (own case final own?) OwnPastFact(own),
  ];

  PlaceFact? get _place {
    final (homeRank, awayRank) = (home.rank, away.rank);
    if (homeRank == null || awayRank == null || home.group != away.group) {
      return null;
    }
    if ((homeRank - awayRank).abs() < _minRankGap) return null;
    return homeRank < awayRank
        ? PlaceFact(isHome: true, rank: homeRank, otherRank: awayRank)
        : PlaceFact(isHome: false, rank: awayRank, otherRank: homeRank);
  }

  /// The team that misses more players. Nothing when they are equal.
  AbsenceFact? get _absences => home.absent == away.absent
      ? null
      : home.absent > away.absent
      ? AbsenceFact(isHome: true, count: home.absent)
      : AbsenceFact(isHome: false, count: away.absent);

  /// The stronger run of the two teams.
  RunFact? get _run {
    final (homeRun, awayRun) = (TeamRun.of(home.form), TeamRun.of(away.form));
    if (homeRun == null && awayRun == null) return null;
    final isHome =
        awayRun == null || homeRun != null && homeRun.index <= awayRun.index;
    return RunFact(isHome: isHome, run: isHome ? homeRun! : awayRun);
  }
}
