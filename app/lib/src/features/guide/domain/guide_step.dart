/// What the guide can point at. See `GuideTarget`.
enum GuideSpot {
  playTab,
  matchesTab,
  newGame,
  friends,
  team,
  shop,
  match,
  firstSteps,
}

/// The steps of the guide, in order. Each is shown on the screen it is about.
enum GuideStep {
  welcome('/home'),
  play('/play', [GuideSpot.newGame, GuideSpot.playTab]),
  friends('/play', [GuideSpot.friends]),
  team('/team', [GuideSpot.team]),
  shop('/shop', [GuideSpot.shop]),
  ticket('/matches', [GuideSpot.match, GuideSpot.matchesTab]),
  start('/home', [GuideSpot.firstSteps]);

  const GuideStep(this.path, [this.spots = const []]);

  final String path;

  /// The first one is scrolled into view.
  final List<GuideSpot> spots;
}
