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
import 'package:tipsterino/src/features/matches/data/match_details_repository.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/domain/match_details.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/match_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/matches_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/state/match_details_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

/// An answer of `get_match` with nothing but the match itself.
Map<String, dynamic> _bare(DateTime kickoff, {String status = 'NS'}) => {
  'fixture_id': 1,
  'league_id': 39,
  'league_name': 'Premier League',
  'kickoff_at': kickoff.toUtc().toIso8601String(),
  'status': status,
  'home_team': 'Hosts',
  'away_team': 'Away',
  'home_club_id': 10,
  'away_club_id': 20,
  'home_goals': null,
  'away_goals': null,
  'home_place': null,
  'away_place': null,
  'absences': null,
  'details': null,
};

Map<String, dynamic> _event(
  int minute,
  String side,
  String type, {
  String? other,
}) => {
  'minute': minute,
  'extra': minute == 45 ? 2 : null,
  'side': side,
  'type': type,
  'player': 'Player $minute',
  'other': other,
};

Map<String, dynamic> _lineup(String coach) => {
  'formation': '4-3-3',
  'coach': coach,
  'starters': [
    {'number': 1, 'name': 'Keeper of $coach'},
  ],
  'substitutes': <Object>[],
};

class _FakeDetails implements MatchDetailsRepository {
  Map<String, dynamic>? answer;
  bool fails = false;

  @override
  Future<MatchDetails?> fetch(int fixtureId) async {
    if (fails) throw Exception('offline');
    final answer = this.answer;
    return answer == null ? null : MatchDetails.fromMap(answer);
  }
}

class _FakeMatches implements MatchesRepository {
  List<Match> matches = [];

  @override
  Future<List<Match>> fetchUpcoming() async => matches;
}

void main() {
  final loc = AppLocalizationsEn();
  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final yesterday = DateTime.now().subtract(const Duration(days: 1));
  late _FakeDetails details;
  late _FakeMatches matches;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    details = _FakeDetails();
    matches = _FakeMatches();
  });

  Match upcoming() => Match(
    id: 1,
    leagueId: 39,
    leagueName: 'Premier League',
    leagueSortOrder: 1,
    kickoffAt: tomorrow,
    bettingClosesAt: tomorrow,
    homeTeam: 'Hosts',
    awayTeam: 'Away',
    odds: MatchOdds(
      home: 2.5,
      draw: 3,
      away: 4,
      updatedAt: DateTime.now(),
      expiresAt: tomorrow,
    ),
  );

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
  }) async {
    tester.view
      ..physicalSize = const Size(440, 2400)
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
          matchesRepositoryProvider.overrideWithValue(matches),
          matchDetailsRepositoryProvider.overrideWithValue(details),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('a guest opens a coming match and can still tip on it', (
    tester,
  ) async {
    matches.matches = [upcoming()];
    details.answer = _bare(tomorrow)
      ..['home_place'] = {'rank': 3, 'points': 1, 'form': 'LLWWDLW'}
      ..['absences'] = [
        {
          'club_id': 10,
          'player': 'Doubtful player',
          'is_doubtful': true,
          'is_suspended': false,
        },
        {
          'club_id': 10,
          'player': 'Suspended player',
          'is_doubtful': false,
          'is_suspended': true,
        },
      ];
    await open(tester, '/matches');
    expect(find.textContaining('Odds updated'), findsNothing);
    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();

    expect(find.byType(MatchScreen), findsOneWidget);
    expect(find.textContaining('Odds updated'), findsOneWidget);
    expect(find.text(loc.day(tomorrow)), findsOneWidget);
    expect(find.text(loc.match_place(3, 1)), findsOneWidget);
    // Only the last five results.
    expect(find.text(loc.league_won), findsNWidgets(3));
    expect(find.text(loc.match_absence_doubtful), findsOneWidget);
    expect(find.text(loc.match_absence_suspended), findsOneWidget);
    expect(find.text(loc.match_absences_none), findsOneWidget);
    expect(find.text(loc.match_lineups_later), findsOneWidget);

    await tester.tap(find.textContaining('2.5'));
    await tester.pumpAndSettle();
    expect(find.text(loc.bet_slip_title), findsWidgets);
  });

  testWidgets('a finished match shows what happened', (tester) async {
    details.answer = _bare(yesterday, status: 'AET')
      ..['home_goals'] = 1
      ..['away_goals'] = 1
      ..['details'] = {
        'halftime_home': 0,
        'halftime_away': 1,
        'venue': 'Stadium',
        'city': null,
        'referee': 'Referee',
        'events': [
          _event(20, 'away', 'own_goal'),
          _event(45, 'home', 'goal', other: 'Helper'),
          _event(60, 'home', 'yellow'),
          _event(70, 'away', 'substitution', other: 'Newcomer'),
          _event(80, 'away', 'var'),
        ],
        'lineups': {'home': _lineup('Ann'), 'away': _lineup('Bob')},
        'statistics': {
          'home': {'possession': 43, 'expected_goals': 1.01, 'fouls': 3},
          'away': {'possession': 57, 'expected_goals': 0.5},
        },
      };
    await open(tester, '/matches/match/1');

    expect(find.text('1–1'), findsOneWidget);
    expect(find.textContaining(loc.match_halftime('0–1')), findsOneWidget);
    expect(find.textContaining(loc.match_regular_time), findsOneWidget);
    expect(find.text(loc.match_event_own_goal), findsOneWidget);
    expect(find.text("45+2'"), findsOneWidget);
    expect(find.text(loc.match_event_assist('Helper')), findsOneWidget);
    expect(find.text('Newcomer'), findsOneWidget);
    expect(find.text("80'"), findsNothing);
    expect(find.text('43%'), findsOneWidget);
    expect(find.text('1.01'), findsOneWidget);
    // Known of one team only.
    expect(find.text(loc.match_stat_fouls), findsNothing);
    expect(find.text('Keeper of Bob'), findsOneWidget);
    expect(find.text(loc.match_venue('Stadium')), findsOneWidget);
    expect(find.text(loc.match_places), findsNothing);
    expect(find.text(loc.match_absences), findsNothing);
  });

  testWidgets('a started match without data waits for the result', (
    tester,
  ) async {
    details.answer = _bare(yesterday);
    await open(tester, '/matches/match/1');
    expect(find.text(loc.match_status_under_way), findsOneWidget);
    expect(find.text(loc.match_lineups_later), findsNothing);
  });

  testWidgets('no link while switched off', (tester) async {
    matches.matches = [upcoming()];
    await open(tester, '/matches', isEnabled: false);
    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();
    expect(find.byType(MatchScreen), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);

    // Its address, typed into a browser, leads to the matches.
    await open(tester, '/matches/match/1', isEnabled: false);
    expect(find.byType(MatchScreen), findsNothing);
    expect(find.byType(MatchesScreen), findsOneWidget);
  });

  testWidgets('no such match, a failure and a wrong address', (tester) async {
    await open(tester, '/matches/match/1');
    expect(find.text(loc.match_not_found), findsOneWidget);

    details.fails = true;
    await open(tester, '/matches/match/2');
    expect(find.text(loc.match_load_error), findsOneWidget);
    details
      ..fails = false
      ..answer = _bare(tomorrow);
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text('Hosts'), findsOneWidget);

    await open(tester, '/matches/match/abc');
    expect(find.byType(MatchesScreen), findsOneWidget);
  });
}
