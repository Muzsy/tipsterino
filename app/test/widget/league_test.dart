import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/club_crests.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/matches/data/league_table_repository.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/domain/league_table.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/league_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/matches_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/state/league_table_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';

Map<String, dynamic> _entry(int rank, {String? group, String? zone}) => {
  'group': group,
  'rank': rank,
  'club_id': rank,
  'club': 'Club $rank',
  'played': 18,
  'won': 10,
  'drawn': 5,
  'lost': 3,
  'goals_for': 30,
  'goals_against': 12,
  'points': 50 - rank,
  'form': 'WWDLW',
  'zone': zone,
};

/// An answer of `get_league_table`.
LeagueTable _table(List<Map<String, dynamic>> standings) =>
    LeagueTable.fromMap({
      'league_id': 271,
      'league_name': 'NB I',
      'season': 2026,
      'synced_at': '2026-12-26T12:00:00+00:00',
      'standings': standings,
      'scorers': [
        for (final (name, goals) in [('First', 9), ('Second', 7), ('Third', 7)])
          {'player': name, 'club': 'Club 1', 'goals': goals, 'assists': 1},
      ],
    });

class _FakeTables implements LeagueTableRepository {
  LeagueTable? table;
  bool fails = false;

  @override
  Future<LeagueTable?> fetch(int leagueId) async {
    if (fails) throw Exception('offline');
    return table;
  }
}

class _FakeMatches implements MatchesRepository {
  @override
  Future<List<Match>> fetchUpcoming() async {
    final kickoff = DateTime.now().add(const Duration(days: 1));
    return [
      Match(
        id: 1,
        leagueId: 271,
        leagueName: 'NB I',
        leagueSortOrder: 1,
        kickoffAt: kickoff,
        bettingClosesAt: kickoff,
        homeTeam: 'Home',
        awayTeam: 'Away',
        odds: null,
      ),
    ];
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late _FakeTables tables;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tables = _FakeTables();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
    double width = 400,
    ClubCrests crests = const ClubCrests(),
  }) async {
    tester.view
      ..physicalSize = Size(width, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.unauthenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'match_data_enabled': isEnabled ? 1 : 0}),
          ),
          clubCrestsProvider.overrideWith((_) async => crests),
          matchesRepositoryProvider.overrideWithValue(_FakeMatches()),
          leagueTableRepositoryProvider.overrideWithValue(tables),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('a guest opens the table from the match list', (tester) async {
    tables.table = _table([
      _entry(1, zone: 'promotion'),
      _entry(2),
      _entry(3, zone: 'relegation'),
    ]);
    await open(tester, '/matches');
    await tester.tap(find.text(loc.league_table));
    await tester.pumpAndSettle();

    expect(find.byType(LeagueScreen), findsOneWidget);
    expect(find.text('NB I'), findsWidgets);
    expect(find.text('Club 3'), findsOneWidget);
    expect(find.text('+18'), findsNWidgets(3));
    expect(find.text('49'), findsOneWidget);
    expect(find.text(loc.league_zone_promotion), findsOneWidget);
    expect(find.text(loc.league_zone_relegation), findsOneWidget);
    expect(find.text(loc.league_won), findsNothing);
  });

  testWidgets('the match list has no link while switched off', (tester) async {
    await open(tester, '/matches', isEnabled: false);
    expect(find.text('NB I'), findsWidgets);
    expect(find.text(loc.league_table), findsNothing);

    // Its address, typed into a browser, leads to the matches.
    await open(tester, '/matches/league/2', isEnabled: false);
    expect(find.byType(LeagueScreen), findsNothing);
    expect(find.byType(MatchesScreen), findsOneWidget);
  });

  testWidgets('a wide screen shows every column and the groups', (
    tester,
  ) async {
    tables.table = _table([
      _entry(1, group: 'Group A'),
      _entry(1, group: 'Group B')..['club'] = 'Other',
    ]);
    await open(tester, '/matches/league/2', width: 1000);

    expect(find.text('Group A'), findsOneWidget);
    expect(find.text('Group B'), findsOneWidget);
    expect(find.text(loc.league_won), findsNWidgets(2));
    expect(find.text('30–12'), findsNWidgets(2));
    expect(find.text(loc.league_zone_promotion), findsNothing);
  });

  testWidgets('scorers with equal goals share a place', (tester) async {
    tables.table = _table([_entry(1)]);
    await open(tester, '/matches/league/271');
    await tester.tap(find.text(loc.league_scorers));
    await tester.pumpAndSettle();

    expect(find.text(loc.league_scorer_goals(9)), findsOneWidget);
    expect(find.text('2'), findsNWidgets(2));
    expect(find.text('3'), findsNothing);
  });

  testWidgets('no table, a failure and a wrong address', (tester) async {
    await open(tester, '/matches/league/271');
    expect(find.text(loc.league_empty), findsOneWidget);

    tables.fails = true;
    await open(tester, '/matches/league/272');
    expect(find.text(loc.league_load_error), findsOneWidget);
    tables
      ..fails = false
      ..table = _table([_entry(1)]);
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text('Club 1'), findsOneWidget);

    await open(tester, '/matches/league/abc');
    expect(find.byType(MatchesScreen), findsOneWidget);
  });

  testWidgets('a known crest replaces the drawing and can fail', (
    tester,
  ) async {
    await open(
      tester,
      '/matches',
      crests: const ClubCrests(urls: {'Home': 'https://example.test/1'}),
    );
    // The test client answers every request with 400: the drawing stays.
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
