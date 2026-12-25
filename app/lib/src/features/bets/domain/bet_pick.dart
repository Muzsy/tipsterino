/// Possible results of the 1X2 market.
enum BetOutcome { home, draw, away }

/// One chosen outcome on the bet slip.
class BetPick {
  const BetPick({
    required this.fixtureId,
    required this.outcome,
    required this.odds,
  });

  final int fixtureId;
  final BetOutcome outcome;

  /// The odds shown when the user made the pick.
  final double odds;
}
