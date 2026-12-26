import 'package:flutter/material.dart' show DateUtils;

import 'package:tipsterino/src/features/bets/domain/bet_pick.dart';

/// 1X2 odds of a match, for regular time.
class MatchOdds {
  const MatchOdds({
    required this.home,
    required this.draw,
    required this.away,
    required this.updatedAt,
    required this.expiresAt,
  });

  final double home;
  final double draw;
  final double away;

  /// When the source last refreshed the odds.
  final DateTime updatedAt;

  /// From this moment the server treats the odds as stale.
  final DateTime expiresAt;

  double of(BetOutcome outcome) => switch (outcome) {
    BetOutcome.home => home,
    BetOutcome.draw => draw,
    BetOutcome.away => away,
  };
}

/// Whether a match can be put on the bet slip.
enum MatchAvailability { open, closed, noOdds, staleOdds }

class Match {
  const Match({
    required this.id,
    required this.leagueId,
    required this.leagueName,
    required this.leagueSortOrder,
    required this.kickoffAt,
    required this.bettingClosesAt,
    required this.homeTeam,
    required this.awayTeam,
    required this.odds,
  });

  /// Parses a row of the `list_upcoming_fixtures` database function.
  factory Match.fromMap(Map<String, dynamic> map) {
    DateTime time(String key) => DateTime.parse(map[key] as String);
    double price(String key) => (map[key] as num).toDouble();

    return Match(
      id: map['fixture_id'] as int,
      leagueId: map['league_id'] as int,
      leagueName: map['league_name'] as String,
      leagueSortOrder: map['league_sort_order'] as int,
      kickoffAt: time('kickoff_at'),
      bettingClosesAt: time('betting_closes_at'),
      homeTeam: map['home_team'] as String,
      awayTeam: map['away_team'] as String,
      odds: map['odds_home'] == null
          ? null
          : MatchOdds(
              home: price('odds_home'),
              draw: price('odds_draw'),
              away: price('odds_away'),
              updatedAt: time('odds_updated_at'),
              expiresAt: time('odds_expire_at'),
            ),
    );
  }

  final int id;
  final int leagueId;
  final String leagueName;
  final int leagueSortOrder;
  final DateTime kickoffAt;
  final DateTime bettingClosesAt;
  final String homeTeam;
  final String awayTeam;
  final MatchOdds? odds;

  /// Kickoff day in the phone's time zone.
  DateTime get localDay => DateUtils.dateOnly(kickoffAt.toLocal());

  MatchAvailability availabilityAt(DateTime now) {
    if (!now.isBefore(bettingClosesAt)) return MatchAvailability.closed;
    final odds = this.odds;
    if (odds == null) return MatchAvailability.noOdds;
    if (!now.isBefore(odds.expiresAt)) return MatchAvailability.staleOdds;
    return MatchAvailability.open;
  }
}
