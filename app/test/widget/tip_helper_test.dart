import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/tip_helper/tip_helper.dart';

import '../support/fake_tip_hints_repository.dart';

class _FakeMatches implements MatchesRepository {
  @override
  Future<List<Match>> fetchUpcoming() async {
    final now = DateTime.now();
    final kickoff = now.add(const Duration(hours: 5));
    return [
      for (final (id, home) in [(1, 'Harbour'), (2, 'Hills')])
        Match(
          id: id,
          leagueId: 39,
          leagueName: 'League',
          leagueSortOrder: 1,
          kickoffAt: kickoff,
          bettingClosesAt: kickoff,
          homeTeam: home,
          awayTeam: 'Visitors',
          odds: MatchOdds(
            home: 1.5,
            draw: 3.4,
            away: 5,
            updatedAt: now,
            expiresAt: kickoff,
          ),
        ),
    ];
  }
}

const _hint = TipHint(
  fixtureId: 1,
  home: TeamHint(rank: 3, form: 'LWWWW'),
  away: TeamHint(rank: 15, absent: 2),
  own: OwnTipPast(tips: 6, hits: 4, isHome: true),
);

void main() {
  final loc = AppLocalizationsEn();
  late FakeTipHintsRepository hints;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    hints = FakeTipHintsRepository([_hint]);
  });

  Future<void> go(WidgetTester tester, String location) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {bool isEnabled = true}) async {
    tester.view.physicalSize = const Size(1320, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'tip_helper_enabled': isEnabled ? 1 : 0}),
          ),
          matchesRepositoryProvider.overrideWithValue(_FakeMatches()),
          tipHintsRepositoryProvider.overrideWithValue(hints),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await go(tester, '/matches');
  }

  Finder fact(String text) => find.textContaining(text, findRichText: true);

  testWidgets('nothing of it shows while it is switched off', (tester) async {
    await open(tester, isEnabled: false);
    expect(find.text('Harbour'), findsOneWidget);
    expect(find.text(loc.tip_helper_title), findsNothing);
    expect(hints.fetches, 0);
    await go(tester, '/settings');
    expect(find.text(loc.settings_theme), findsOneWidget);
    expect(find.text(loc.tip_helper_title), findsNothing);
  });

  testWidgets('the facts fold to a line, only on the match with facts', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(loc.tip_helper_title), findsOneWidget);
    expect(fact('Harbour: ${loc.tip_helper_place(3, 15)}'), findsOneWidget);
    expect(fact('Visitors: ${loc.tip_helper_absent(2)}'), findsOneWidget);
    expect(fact('Harbour: ${loc.tip_helper_own_team(4, 6)}'), findsOneWidget);
    // Two facts about the match are enough.
    expect(fact(loc.tip_helper_run('fourWon')), findsNothing);

    await tester.tap(find.text(loc.tip_helper_title));
    await tester.pumpAndSettle();
    expect(fact(loc.tip_helper_place(3, 15)), findsNothing);
    await tester.tap(find.text(loc.tip_helper_title));
    await tester.pumpAndSettle();
    expect(fact(loc.tip_helper_place(3, 15)), findsOneWidget);
  });

  testWidgets('it is switched off in the settings, and stays off', (
    tester,
  ) async {
    await open(tester);
    await go(tester, '/settings');
    await tester.tap(find.text(loc.tip_helper_title));
    await tester.pumpAndSettle();
    await go(tester, '/matches');
    expect(find.text(loc.tip_helper_title), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('tip_helper'), isFalse);
  });

  test('a run is said only when it stands out', () {
    expect(TeamRun.of('LLLWWWWW'), TeamRun.allWon);
    expect(TeamRun.of('WWDDW'), TeamRun.unbeaten);
    expect(TeamRun.of('LDDLL'), TeamRun.winless);
    expect(TeamRun.of('WLWDW'), isNull);
    expect(TeamRun.of('WWWW'), isNull);
  });

  test('places compare only in the same table and with a real gap', () {
    List<TipFact> facts(TeamHint home, TeamHint away) =>
        TipHint(fixtureId: 1, home: home, away: away).facts;
    expect(facts(const TeamHint(rank: 1), const TeamHint(rank: 3)), isEmpty);
    expect(
      facts(
        const TeamHint(rank: 1, group: 'A'),
        const TeamHint(rank: 9, group: 'B'),
      ),
      isEmpty,
    );
    final [fact] = facts(const TeamHint(rank: 9), const TeamHint(rank: 1));
    expect(fact.isHome, isFalse);
  });

  test('the answer of the server is understood', () {
    final hint = TipHint.fromMap(const {
      'fixture_id': 1,
      'home': {'absent': 0},
      'away': {'rank': 2, 'group': null, 'form': null, 'absent': 1},
      'own': {'side': null, 'tips': 5, 'hits': 0},
    });
    expect(hint.facts, hasLength(2));
    expect(hint.facts.last.isHome, isNull);
  });
}
