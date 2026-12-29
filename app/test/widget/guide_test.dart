import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/guide/data/guide_repository.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/guide/presentation/widgets/guide_card.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/matches/data/matches_repository.dart';
import 'package:tipsterino/src/features/matches/domain/match.dart';
import 'package:tipsterino/src/features/matches/presentation/state/leagues_providers.dart';
import 'package:tipsterino/src/features/matches/presentation/state/matches_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_challenges_repository.dart';
import '../support/fake_leagues_repository.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_shop_repository.dart';
import '../support/fake_tasks_repository.dart';
import '../support/fake_team_chat_repository.dart';
import '../support/fake_teams_repository.dart';

final _now = DateTime(2030, 1, 9, 12);

class _FakeGuide implements GuideRepository {
  bool isNew = true;
  bool fails = false;
  int seen = 0;

  @override
  Future<bool> isDue() async => isNew;

  @override
  Future<void> markSeen() async {
    if (fails) throw Exception('offline');
    seen++;
  }
}

class _FakeMatches implements MatchesRepository {
  @override
  Future<List<Match>> fetchUpcoming() async => [
    for (final (index, (home, away)) in const [
      ('Hull City', 'Leeds'),
      ('Paks', 'MTK'),
      ('Tottenham', 'Brighton'),
    ].indexed)
      Match(
        id: index,
        leagueId: 39,
        leagueName: 'Premier League',
        leagueSortOrder: 1,
        kickoffAt: _now.add(const Duration(hours: 8)),
        bettingClosesAt: _now.add(const Duration(hours: 7)),
        homeTeam: home,
        awayTeam: away,
        odds: MatchOdds(
          home: 4.4,
          draw: 3.4,
          away: 1.75,
          updatedAt: _now,
          expiresAt: _now.add(const Duration(hours: 6)),
        ),
      ),
  ];
}

FirstStep _step(String code, String title) => FirstStep(
  code: code,
  titles: {'hu': title, 'en': title},
  xp: 20,
  isCompleted: false,
);

void main() {
  final loc = AppLocalizationsHu();
  late _FakeGuide guide;
  late Map<String, int> settings;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    guide = _FakeGuide();
    settings = {
      'guide_enabled': 1,
      'play_tab_enabled': 1,
      'play_hub_enabled': 1,
      'machine_enabled': 1,
      'machine_games_enabled': 1,
      'machine_games_per_day': 1,
      'teams_enabled': 1,
      'home_highlights_enabled': 1,
    };
  });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(390, 800),
    AppLook look = AppLook.stickers,
    ThemeMode mode = ThemeMode.light,
    double textScale = 1,
  }) async {
    await loadAppFonts(tester);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          initialDisplaySettingsProvider.overrideWithValue(
            DisplaySettings(
              locale: const Locale('hu'),
              look: look,
              themeMode: mode,
            ),
          ),
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          currentUserIdProvider.overrideWithValue('me'),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith((_) async => AppSettings(settings)),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          guideRepositoryProvider.overrideWithValue(guide),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile(level: 1)),
          ),
          shopRepositoryProvider.overrideWithValue(FakeShopRepository()),
          teamsRepositoryProvider.overrideWithValue(FakeTeamsRepository()),
          teamChatRepositoryProvider.overrideWithValue(
            FakeTeamChatRepository(),
          ),
          challengesRepositoryProvider.overrideWithValue(
            FakeChallengesRepository(),
          ),
          matchesRepositoryProvider.overrideWithValue(_FakeMatches()),
          leaguesRepositoryProvider.overrideWithValue(FakeLeaguesRepository()),
          tasksRepositoryProvider.overrideWithValue(
            FakeTasksRepository(
              TaskBoard(
                xp: 0,
                level: 1,
                levelXp: 0,
                nextLevelXp: 100,
                tasks: const [],
                firstSteps: [
                  _step('machine', 'Játssz egyet a gép ellen'),
                  _step('friend', 'Szerezz egy barátot'),
                  _step('challenge', 'Játssz egy kihívást egy barátoddal'),
                  _step('team', 'Lépj be egy csapatba, vagy alapíts egyet'),
                  _step('ticket', 'Add le az első szelvényedet'),
                ],
              ),
            ),
          ),
          machineRoundProvider.overrideWith((_) async => null),
          machineGamesProvider.overrideWith((_) async => const []),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  String location(WidgetTester tester) => GoRouter.of(
    tester.element(find.byType(Scaffold).last),
  ).state.uri.toString();

  /// The bright place and the card must not cover each other.
  void expectSpotVisible(WidgetTester tester, GuideSpot spot) {
    final target = tester.getRect(
      find.byWidgetPredicate((w) => w is GuideTarget && w.spot == spot),
    );
    final card = tester.getRect(
      find.descendant(of: find.byType(GuideCard), matching: find.byType(Card)),
    );
    expect(target.top, greaterThanOrEqualTo(0), reason: '$spot');
    expect(target.top, lessThan(card.top), reason: '$spot');
  }

  testWidgets('leads a new player through the screens to the first game', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text(loc.guide_welcome_name('nick_me')), findsOneWidget);

    await tap(tester, loc.guide_begin);
    expect(location(tester), '/play');
    expect(find.text(loc.guide_play), findsOneWidget);
    expectSpotVisible(tester, GuideSpot.newGame);

    await tap(tester, loc.guide_next);
    expect(location(tester), '/play');
    expect(find.text(loc.guide_friends), findsOneWidget);
    expectSpotVisible(tester, GuideSpot.friends);

    await tap(tester, loc.guide_next);
    expect(location(tester), '/team');
    expect(find.text(loc.guide_team), findsOneWidget);
    expect(find.text(loc.guide_team_xp), findsOneWidget);
    expectSpotVisible(tester, GuideSpot.team);

    await tap(tester, loc.guide_next);
    expect(location(tester), '/matches');
    expect(find.text(loc.guide_ticket), findsOneWidget);
    expectSpotVisible(tester, GuideSpot.match);

    await tap(tester, loc.guide_next);
    expect(location(tester), '/home');
    expect(
      find.text('${loc.guide_start_machine} ${loc.guide_start_steps}'),
      findsOneWidget,
    );
    expectSpotVisible(tester, GuideSpot.firstSteps);
    expect(guide.seen, 0);

    await tap(tester, loc.guide_play_machine);
    expect(find.byType(GuideCard), findsNothing);
    expect(location(tester), '/machine/new');
    expect(guide.seen, 1);
  });

  testWidgets('can be skipped, and does not come back even if saving fails', (
    tester,
  ) async {
    guide.fails = true;
    await pump(tester);
    await tap(tester, loc.guide_skip);
    expect(find.byType(GuideCard), findsNothing);

    await tap(tester, loc.matchesTab);
    await tester.tap(find.byIcon(Icons.home));
    await tester.pumpAndSettle();
    expect(location(tester), '/home');
    expect(find.byType(GuideCard), findsNothing);
  });

  testWidgets('nothing below can be tapped, and Escape closes it', (
    tester,
  ) async {
    await pump(tester);
    await tester.tapAt(tester.getCenter(find.byIcon(Icons.sports_soccer)));
    await tester.pumpAndSettle();
    expect(location(tester), '/home');
    expect(find.byType(GuideCard), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(GuideCard), findsNothing);
    expect(guide.seen, 1);
  });

  testWidgets('an old player starts it from the settings', (tester) async {
    guide.isNew = false;
    await pump(tester);
    expect(find.byType(GuideCard), findsNothing);

    GoRouter.of(tester.element(find.byType(Scaffold).last)).go('/settings');
    await tester.pumpAndSettle();
    await tap(tester, loc.guide_title);
    expect(location(tester), '/home');
    expect(find.text(loc.guide_begin), findsOneWidget);
  });

  testWidgets('has no step for what is switched off', (tester) async {
    settings
      ..['teams_enabled'] = 0
      ..['machine_games_enabled'] = 0;
    await pump(tester);
    await tap(tester, loc.guide_begin);
    await tap(tester, loc.guide_next);
    await tap(tester, loc.guide_next);
    expect(location(tester), '/matches');
    await tap(tester, loc.guide_next);
    expect(find.text(loc.guide_play_machine), findsNothing);
    await tap(tester, loc.guide_look_around);
    expect(find.byType(GuideCard), findsNothing);
    expect(location(tester), '/home');
  });

  testWidgets('shows the shop to those who have it', (tester) async {
    settings['shop_enabled'] = 1;
    await pump(tester);
    await tap(tester, loc.guide_begin);
    for (var i = 0; i < 3; i++) {
      await tap(tester, loc.guide_next);
    }
    expect(location(tester), '/shop');
    expect(find.text(loc.guide_shop), findsOneWidget);
    expect(
      find.text(loc.guide_shop_points(loc.shop_points(1), loc.shop_points(2))),
      findsOneWidget,
    );
    expectSpotVisible(tester, GuideSpot.shop);
    await tap(tester, loc.guide_next);
    expect(location(tester), '/matches');
  });

  testWidgets('is not there while switched off', (tester) async {
    settings['guide_enabled'] = 0;
    await pump(tester);
    expect(find.byType(GuideCard), findsNothing);
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go('/settings');
    await tester.pumpAndSettle();
    expect(find.text(loc.guide_title), findsNothing);
  });

  testWidgets('fits a small phone with large letters', (tester) async {
    await pump(tester, size: const Size(360, 568), textScale: 1.3);
    await tap(tester, loc.guide_begin);
    for (var i = 0; i < 4; i++) {
      await tap(tester, loc.guide_next);
    }
    await tap(tester, loc.guide_look_around);
    expect(find.byType(GuideCard), findsNothing);
  });
}
