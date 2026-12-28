@Tags(['live-supabase'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/matches/data/leagues_repository.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';

import '../support/live_supabase.dart';

/// Expects the sync-fixtures function to have loaded the sample matches.
void main() {
  test('a guest reads the synced matches', () async {
    final client = createLiveSupabaseClient();
    final matches = await SupabaseMatchesRepository(client).fetchUpcoming();

    expect(matches, isNotEmpty);
    expect(matches.where((match) => match.odds != null), isNotEmpty);
    for (final match in matches) {
      expect(match.bettingClosesAt.isBefore(match.kickoffAt), isTrue);
    }
  });

  test('a guest reads the leagues of the matches', () async {
    final client = createLiveSupabaseClient();
    final leagues = await SupabaseLeaguesRepository(client).fetchAll();
    final matches = await SupabaseMatchesRepository(client).fetchUpcoming();

    expect({
      for (final league in leagues) league.id,
    }, containsAll({for (final match in matches) match.leagueId}));
    expect(leagues.where((league) => league.isFeatured), isNotEmpty);
  });

  test('a guest cannot touch the tables behind the list', () async {
    final client = createLiveSupabaseClient();
    final isDenied = throwsA(
      isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
    );

    for (final table in ['leagues', 'fixtures', 'odds']) {
      await expectLater(client.from(table).select(), isDenied);
    }
    await expectLater(
      client.from('odds').update({'home': 100}).gt('fixture_id', 0),
      isDenied,
    );
  });
}
