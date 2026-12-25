import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/domain/matches_filter.dart';

Map<String, dynamic> _row({bool withOdds = true}) => {
  'fixture_id': 1,
  'league_id': 39,
  'league_name': 'Premier League',
  'league_sort_order': 30,
  'kickoff_at': '2026-12-26T15:00:00+00:00',
  'betting_closes_at': '2026-12-26T14:58:00+00:00',
  'home_team': 'Fulham',
  'away_team': 'Everton',
  'odds_home': withOdds ? 2 : null,
  'odds_draw': withOdds ? 3.4 : null,
  'odds_away': withOdds ? 4.2 : null,
  'odds_updated_at': withOdds ? '2026-12-26T08:00:00+00:00' : null,
  'odds_expire_at': withOdds ? '2026-12-26T14:00:00+00:00' : null,
};

void main() {
  test('parses whole-number odds and missing odds', () {
    expect(Match.fromMap(_row()).odds!.home, 2.0);
    expect(Match.fromMap(_row(withOdds: false)).odds, isNull);
  });

  test('availability follows the times sent by the server', () {
    final match = Match.fromMap(_row());

    MatchAvailability at(String time) =>
        match.availabilityAt(DateTime.parse('2026-12-26T${time}Z'));

    expect(at('13:59:59'), MatchAvailability.open);
    expect(at('14:00:00'), MatchAvailability.staleOdds);
    expect(at('14:58:00'), MatchAvailability.closed);
    expect(
      Match.fromMap(
        _row(withOdds: false),
      ).availabilityAt(DateTime.utc(2026, 12, 26)),
      MatchAvailability.noOdds,
    );
  });

  test('filter combines day and league', () {
    final match = Match.fromMap(_row());
    final nextDay = match.localDay.add(const Duration(days: 1));

    expect(const MatchesFilter().matches(match), isTrue);
    expect(
      MatchesFilter(day: match.localDay, leagueId: 39).matches(match),
      isTrue,
    );
    expect(MatchesFilter(day: nextDay, leagueId: 39).matches(match), isFalse);
    expect(const MatchesFilter(leagueId: 40).matches(match), isFalse);
  });
}
