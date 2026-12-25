/// Possible results of the 1X2 market.
enum BetOutcome { home, draw, away }

/// One chosen outcome on the bet slip, with what the slip shows of the match.
class BetPick {
  const BetPick({
    required this.fixtureId,
    required this.outcome,
    required this.odds,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffAt,
    required this.bettingClosesAt,
  });

  factory BetPick.fromJson(Map<String, dynamic> json) => BetPick(
    fixtureId: json['fixture_id'] as int,
    outcome: BetOutcome.values.byName(json['outcome'] as String),
    odds: (json['odds'] as num).toDouble(),
    homeTeam: json['home_team'] as String,
    awayTeam: json['away_team'] as String,
    kickoffAt: DateTime.parse(json['kickoff_at'] as String),
    bettingClosesAt: DateTime.parse(json['betting_closes_at'] as String),
  );

  final int fixtureId;
  final BetOutcome outcome;

  /// The odds the user last saw and approved.
  final double odds;
  final String homeTeam;
  final String awayTeam;
  final DateTime kickoffAt;
  final DateTime bettingClosesAt;

  bool isClosedAt(DateTime now) => !now.isBefore(bettingClosesAt);

  BetPick withOdds(double odds) => BetPick(
    fixtureId: fixtureId,
    outcome: outcome,
    odds: odds,
    homeTeam: homeTeam,
    awayTeam: awayTeam,
    kickoffAt: kickoffAt,
    bettingClosesAt: bettingClosesAt,
  );

  Map<String, dynamic> toJson() => {
    'fixture_id': fixtureId,
    'outcome': outcome.name,
    'odds': odds,
    'home_team': homeTeam,
    'away_team': awayTeam,
    'kickoff_at': kickoffAt.toUtc().toIso8601String(),
    'betting_closes_at': bettingClosesAt.toUtc().toIso8601String(),
  };
}
