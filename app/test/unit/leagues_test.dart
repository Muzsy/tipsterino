import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/features/home/presentation/state/home_providers.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/league_labels.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';

void main() {
  test('a country has a name in both languages, an unknown one none', () {
    final (en, hu) = (AppLocalizationsEn(), AppLocalizationsHu());
    expect(en.country('GB-ENG'), 'England');
    expect(hu.country('GB-ENG'), 'Anglia');
    expect(hu.country('EU'), 'Európa');
    expect(en.country('XX'), isNull);
    expect(en.country(null), isNull);
  });

  test('the front page prefers the own leagues, in the order of kickoff', () {
    final now = DateTime(2030, 1, 10, 12);
    Match match(int leagueId, int hour) {
      final kickoff = DateTime(2030, 1, 10, hour);
      return Match(
        id: hour,
        leagueId: leagueId,
        leagueName: '',
        leagueSortOrder: 1,
        kickoffAt: kickoff,
        bettingClosesAt: kickoff,
        homeTeam: '',
        awayTeam: '',
        odds: null,
      );
    }

    final matches = [
      for (final h in [13, 14, 15]) match(2, h),
      match(1, 16),
    ];
    List<int> shown(Set<int> own) => [
      for (final match in nextMatchesToday(
        matches,
        now,
        LeagueSplit(const {}, own),
      ))
        match.kickoffAt.hour,
    ];
    expect(shown({1}), [13, 14, 16]);
    expect(shown({2}), [13, 14, 15]);
  });
}
