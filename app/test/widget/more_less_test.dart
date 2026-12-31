import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/more_less/domain/more_less_game.dart';
import 'package:tipsterino/src/features/more_less/presentation/state/more_less_providers.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_break.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_end.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_poster.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_scene.dart';
import 'package:tipsterino/src/features/penalty/presentation/state/penalty_providers.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_poster.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_challenges_repository.dart';
import '../support/fake_more_less_repository.dart';
import '../support/fake_penalty_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeMoreLessRepository games;
  late FakePenaltyRepository penalties;
  late int isEnabled;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    games = FakeMoreLessRepository();
    penalties = FakePenaltyRepository();
    isEnabled = 1;
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(
    WidgetTester tester,
    String path, {
    Size size = const Size(390, 1400),
    AppLook look = AppLook.stickers,
    Locale locale = const Locale('en'),
    bool hasPenalty = true,
  }) async {
    await loadAppFonts(tester);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          initialDisplaySettingsProvider.overrideWithValue(
            DisplaySettings(locale: locale, look: look),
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
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'play_tab_enabled': 1,
              'play_hub_enabled': 1,
              moreLessSetting: isEnabled,
              penaltySetting: hasPenalty ? 1 : 0,
              'more_less_answer_hours': 24,
            }),
          ),
          clockProvider.overrideWith(
            (_) => Stream.value(DateTime.utc(2030, 1, 9, 12)),
          ),
          challengesRepositoryProvider.overrideWithValue(
            FakeChallengesRepository(),
          ),
          penaltyRepositoryProvider.overrideWithValue(penalties),
          moreLessRepositoryProvider.overrideWithValue(games),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await settle(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(path);
    await settle(tester);
  }

  /// Until the answer was on the screen long enough.
  Future<void> rest(WidgetTester tester) async {
    await tester.pump(MoreLessScene.rest);
    await settle(tester);
  }

  String location(WidgetTester tester) => GoRouter.of(
    tester.element(find.byType(Scaffold).last),
  ).state.uri.toString();

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  /// A game against the machine after [turn] questions.
  MoreLessGame after(int turn, {List<Map<String, dynamic>>? rounds}) =>
      testMoreLess(
        'g',
        rounds:
            rounds ??
            [
              testMoreLessRound(known: turn + 1),
              if (turn >= 5)
                testMoreLessRound(round: 2, topic: 'won', league: 'La Liga'),
            ],
        answers: [
          for (var i = 1; i <= turn; i++) ...[
            testMoreLessAnswer(i, 1),
            testMoreLessAnswer(i, 2, goals: i.isEven ? 1 : 0),
          ],
        ],
        current: testMoreLessTurn(turn + 1),
      );

  testWidgets('the poster is there only when it is switched on', (
    tester,
  ) async {
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.byType(PenaltyPoster), findsOneWidget);
    await tap(tester, find.byType(MoreLessPoster));
    expect(location(tester), '/more-less');

    await pump(tester, '/play', size: const Size(390, 3000), hasPenalty: false);
    expect(find.text(loc.play_quick_games), findsOneWidget);
    // Friends see who is here with this game alone too.
    expect(penalties.presences, greaterThan(1));

    isEnabled = 0;
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.byType(MoreLessPoster), findsNothing);
    await pump(tester, '/more-less');
    expect(location(tester), '/home');
  });

  testWidgets('a game against the machine about a league', (tester) async {
    games.replies.add(after(0));
    await pump(tester, '/more-less');
    await tap(tester, find.text('NB I'));
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_play));
    expect(games.started.single.leagueId, 271);
    expect(games.started.single.friendIds, isEmpty);
    expect(location(tester), '/more-less/g');
    expect(
      find.text('This season, did Fulham score more goals or fewer?'),
      findsOneWidget,
    );
    expect(
      find.text(loc.more_less_only_league('Premier League')),
      findsOneWidget,
    );
  });

  testWidgets('several friends can be chosen, but seven at most', (
    tester,
  ) async {
    games.options = MoreLessOptions(
      machineLeft: 0,
      leagues: games.options.leagues,
      friends: [
        for (var i = 1; i <= 8; i++)
          (
            profile: FriendProfile(id: 'f$i', nickname: 'Friend $i'),
            isHere: i == 1,
          ),
      ],
    );
    await pump(tester, '/more-less', size: const Size(390, 2000));
    expect(find.text(loc.more_less_machine_used), findsOneWidget);
    for (var i = 1; i <= 8; i++) {
      await tap(tester, find.text('Friend $i'));
    }
    games.replies.add(const MoreLessRefused('declined_today', friendId: 'f2'));
    await tap(tester, find.text(loc.more_less_play_friends(7)));
    expect(games.started.single.friendIds, [
      for (var i = 1; i <= 7; i++) 'f$i',
    ]);
    expect(find.text(loc.more_less_error_declined('Friend 2')), findsOneWidget);
    expect(location(tester), '/more-less');
  });

  testWidgets('without numbers there is nothing to start', (tester) async {
    games.options = const MoreLessOptions(
      machineLeft: 3,
      friends: [],
      leagues: [],
    );
    await pump(tester, '/more-less');
    expect(find.text(loc.more_less_no_data), findsOneWidget);
    expect(find.widgetWithText(FilledButton, loc.penalty_play), findsNothing);
  });

  testWidgets('an answer shows the number, then the next question comes', (
    tester,
  ) async {
    games.game = after(0);
    await pump(tester, '/more-less/g');
    expect(find.text('?'), findsWidgets);
    await tap(tester, find.byType(Checkbox));
    games.replies.add(after(1));
    await tap(tester, find.text(loc.more_less_less));
    expect(games.chosen.single, (
      turn: 1,
      choice: MoreLessChoice.less,
      isCaptain: true,
    ));
    expect(find.text('Fulham 21, Liverpool 34'), findsOneWidget);
    expect(find.text(loc.more_less_right), findsWidgets);
    expect(find.text(loc.penalty_score(1, 0)), findsOneWidget);
    expect(find.text(loc.more_less_more).hitTestable(), findsNothing);

    await rest(tester);
    expect(
      find.text('This season, did Arsenal score more goals or fewer?'),
      findsOneWidget,
    );
  });

  testWidgets('the arrows of the keyboard answer too', (tester) async {
    games.game = after(0);
    await pump(tester, '/more-less/g', size: const Size(1280, 800));
    expect(find.text(loc.more_less_keys), findsOneWidget);
    games.replies.add(after(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await settle(tester);
    expect(games.chosen.single.choice, MoreLessChoice.more);
    await rest(tester);
  });

  testWidgets('an answer that was not sent can be given again', (tester) async {
    games.game = after(0);
    await pump(tester, '/more-less/g');
    games.replies.add(Exception('offline'));
    await tap(tester, find.text(loc.more_less_more));
    expect(find.text(loc.unknown_error_try_again), findsOneWidget);
    expect(find.text(loc.more_less_more), findsOneWidget);
  });

  testWidgets('half time tells what comes next', (tester) async {
    games.game = after(4);
    await pump(tester, '/more-less/g');
    games.replies.add(after(5));
    await tap(tester, find.text(loc.more_less_more));
    await rest(tester);
    expect(find.byType(MoreLessBreak), findsOneWidget);
    expect(find.text(loc.more_less_leading), findsOneWidget);
    expect(find.text(loc.more_less_topic('won')), findsOneWidget);
    await tap(tester, find.text(loc.more_less_go_second));
    expect(
      find.text('This season, did Fulham win more often or less often?'),
      findsOneWidget,
    );
    expect(find.text(loc.more_less_half(2)), findsOneWidget);
  });

  testWidgets('whoever plays alone starts the clock of each question', (
    tester,
  ) async {
    final players = [
      testMoreLessPlayer(1, isMe: true),
      testMoreLessPlayer(2, name: 'Zsófi', status: 'invited', isHere: false),
    ];
    MoreLessGame at(int turn, {bool isPaused = false}) => testMoreLess(
      'g',
      mode: 'friends',
      players: players,
      rounds: [testMoreLessRound(known: isPaused ? turn : turn)],
      answers: [
        for (var i = 1; i < turn; i++) testMoreLessAnswer(i, 1, goals: 0),
      ],
      current: testMoreLessTurn(
        turn,
        isPaused: isPaused,
        msLeft: isPaused ? null : 10000,
      ),
    );
    games.game = at(1, isPaused: true);
    await pump(tester, '/more-less/g');
    expect(find.text(loc.more_less_ready), findsOneWidget);
    games.replies.add(at(1));
    await tap(tester, find.text(loc.more_less_start));
    games.replies.add(at(2, isPaused: true));
    await tap(tester, find.text(loc.more_less_more));
    expect(find.text(loc.more_less_later('Zsófi')), findsOneWidget);
    expect(games.goneOn, 1);
    games.replies.add(at(2));
    await rest(tester);
    expect(games.goneOn, 2);
    expect(find.text(loc.more_less_more), findsOneWidget);
    await pump(tester, '/play');
  });

  testWidgets('an invitation can be accepted into the lobby', (tester) async {
    List<Map<String, dynamic>> players(String mine) => [
      testMoreLessPlayer(2, isMe: true, status: mine),
      testMoreLessPlayer(1, name: 'Zsófi', status: 'joined'),
      testMoreLessPlayer(3, name: 'Bence', status: 'invited', isHere: false),
    ];
    MoreLessGame lobby(String mine) => testMoreLess(
      'g',
      mode: 'friends',
      status: 'lobby',
      isCreator: false,
      players: players(mine),
      rounds: const [],
    );
    games.game = lobby('invited');
    games.all = [games.game!];
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.text(loc.more_less_invited('Zsófi')), findsOneWidget);
    await tap(tester, find.text(loc.more_less_play));
    expect(find.text(loc.more_less_invited_live('Zsófi')), findsOneWidget);
    games.replies.add(lobby('joined'));
    await tap(tester, find.text(loc.more_less_accept));
    expect(games.answered, [true]);
    expect(find.text(loc.more_less_starts_soon), findsOneWidget);
    expect(find.text(loc.more_less_start), findsNothing);
    await pump(tester, '/play');
  });

  testWidgets('several players end on a podium', (tester) async {
    games.game = testMoreLess(
      'g',
      mode: 'friends',
      status: 'finished',
      result: 'lost',
      players: [
        testMoreLessPlayer(1, isMe: true, status: 'done', place: 2),
        testMoreLessPlayer(2, name: 'Zsófi', status: 'done', place: 1),
        testMoreLessPlayer(3, name: 'Bence', status: 'missed'),
        testMoreLessPlayer(4, name: 'Lili', status: 'done', place: 3),
      ],
      answers: [
        testMoreLessAnswer(1, 1),
        testMoreLessAnswer(1, 2, goals: 2, isCaptain: true),
        testMoreLessAnswer(1, 4, goals: 0),
      ],
    );
    await pump(tester, '/more-less/g');
    expect(find.byType(MoreLessEnd), findsOneWidget);
    expect(find.text(loc.more_less_place(2, 'Zsófi')), findsOneWidget);
    expect(find.text('Bence'), findsNothing);
    games.replies.add(after(0));
    await tap(tester, find.text(loc.more_less_again));
    expect(games.started.single.friendIds, ['zsófi', 'lili']);
  });

  for (final (look, height) in [
    for (final look in AppLook.values) ...[(look, 844.0), (look, 664.0)],
  ]) {
    testWidgets('${look.name}: nothing to scroll for at $height', (
      tester,
    ) async {
      // The longest question, of a company.
      games.game = testMoreLess(
        'g',
        mode: 'friends',
        isLive: true,
        players: [
          testMoreLessPlayer(1, isMe: true),
          testMoreLessPlayer(2, name: 'Zsófi'),
          testMoreLessPlayer(3, name: 'Bence'),
        ],
        rounds: [
          testMoreLessRound(
            topic: 'away_won',
            items: [('Real Madrid', 9), ('Manchester City', 4)],
          ),
        ],
        current: testMoreLessTurn(1, msLeft: 10000),
      );
      await pump(
        tester,
        '/more-less/g',
        look: look,
        locale: const Locale('hu'),
        size: Size(390, height),
      );
      final page = tester.getRect(find.byType(CustomScrollView));
      expect(
        tester.getRect(find.byType(CheckboxListTile)).bottom,
        lessThanOrEqualTo(page.bottom),
      );
      expect(
        tester
            .state<ScrollableState>(
              find.descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .maxScrollExtent,
        0,
      );
      await pump(tester, '/play');
    });
  }

  for (final look in AppLook.values) {
    testWidgets('${look.name}: fits on a small phone in Hungarian', (
      tester,
    ) async {
      games.game = testMoreLess(
        'g',
        rounds: [
          testMoreLessRound(
            topic: 'away_won',
            items: [('Borussia Mönchengladbach', 9), ('1899 Hoffenheim', 4)],
          ),
        ],
        current: testMoreLessTurn(1),
      );
      await pump(
        tester,
        '/more-less/g',
        look: look,
        locale: const Locale('hu'),
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
      await pump(
        tester,
        '/more-less',
        look: look,
        locale: const Locale('hu'),
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
