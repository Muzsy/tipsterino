import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:tipsterino/src/features/penalty/domain/penalty_duel.dart';
import 'package:tipsterino/src/features/penalty/presentation/state/penalty_providers.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_poster.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_scene.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/play_game_tile.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_challenges_repository.dart';
import '../support/fake_penalty_repository.dart';

const _friend = FriendProfile(id: 'zsofi', nickname: 'Zsófi', avatarKey: 'owl');

void main() {
  final loc = AppLocalizationsEn();
  late FakePenaltyRepository penalties;
  late int isEnabled;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
    DisplaySettings display = const DisplaySettings(locale: Locale('en')),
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
          initialDisplaySettingsProvider.overrideWithValue(display),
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
              'machine_games_enabled': 1,
              penaltySetting: isEnabled,
              'penalty_answer_hours': 24,
            }),
          ),
          clockProvider.overrideWith(
            (_) => Stream.value(DateTime.utc(2030, 1, 9, 12)),
          ),
          challengesRepositoryProvider.overrideWithValue(
            FakeChallengesRepository(),
          ),
          penaltyRepositoryProvider.overrideWithValue(penalties),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await settle(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(path);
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

  Finder shoot(String direction) =>
      find.bySemanticsLabel(loc.penalty_shoot_to(direction));
  Finder dive(String direction) =>
      find.bySemanticsLabel(loc.penalty_dive_to(direction));

  testWidgets('the Play tab has two blocks only with quick games', (
    tester,
  ) async {
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.text(loc.play_tip_games), findsOneWidget);
    expect(find.text(loc.play_quick_games), findsOneWidget);
    expect(find.text(loc.play_new), findsNothing);
    expect(penalties.presences, 1);
    await tap(tester, find.byType(PenaltyPoster));
    expect(location(tester), '/penalty');

    isEnabled = 0;
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.text(loc.play_new), findsOneWidget);
    expect(find.byType(PenaltyPoster), findsNothing);
    await pump(tester, '/penalty');
    expect(location(tester), '/home');
    expect(penalties.presences, 1);
  });

  testWidgets('an answer that is waited for is on the Play tab', (
    tester,
  ) async {
    penalties.all = [
      testPenalty('p1', mode: 'sent', status: 'invited', isCreator: false),
      testPenalty('p2', mode: 'sent', status: 'invited'),
    ];
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.text(loc.play_waiting), findsOneWidget);
    expect(find.text(loc.play_running), findsOneWidget);
    penalties.duel = testPenalty(
      'p1',
      mode: 'sent',
      status: 'invited',
      isCreator: false,
      current: testTurn(1, isMine: true),
    );
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_shoot));
    expect(location(tester), '/penalty/p1');
    expect(find.byType(PlayGameTile), findsNothing);

    penalties.answers.add(const PenaltyRefused('closed'));
    await tap(tester, find.text(loc.penalty_decline));
    expect(penalties.answered, [false]);
    expect(location(tester), '/play');
  });

  testWidgets('a duel against the machine', (tester) async {
    penalties.answers.add(
      testPenalty('m1', current: testTurn(1, isMine: true)),
    );
    await pump(tester, '/penalty');
    expect(find.text(loc.penalty_no_friends), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_play));
    expect(location(tester), '/penalty/m1');

    // A shot that did not arrive can be tried again.
    await tap(tester, find.text(loc.penalty_hint_say('right')));
    penalties.answers.add(Exception('offline'));
    await tap(tester, shoot('left'));
    expect(find.text(loc.unknown_error_try_again), findsOneWidget);
    final first = testKick(1, isMine: true);
    penalties.answers.add(
      testPenalty(
        'm1',
        kicks: [first],
        current: testTurn(2, isMine: false, hint: 'left'),
      ),
    );
    await tap(tester, shoot('left'));
    const sent = (
      turn: 1,
      direction: PenaltyDirection.left,
      hint: PenaltyDirection.right,
    );
    expect(penalties.chosen, [sent, sent]);
    expect(penalties.hints, isEmpty);
    expect(find.text(loc.penalty_goal), findsWidgets);
    expect(dive('left'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text(loc.penalty_say_shoot('left')), findsOneWidget);
    penalties.answers.add(
      testPenalty(
        'm1',
        status: 'finished',
        result: 'won',
        xp: 5,
        nextWinXp: 0,
        kicks: [
          first,
          testKick(2, isMine: false, dive: 'left'),
        ],
      ),
    );
    await tap(tester, dive('left'));
    expect(find.text(loc.penalty_you_saved), findsWidgets);
    expect(find.text(loc.machine_status_won), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text(loc.machine_status_won), findsOneWidget);
    expect(find.text(loc.penalty_score(1, 0)), findsOneWidget);
    expect(find.text(loc.penalty_xp_won), findsOneWidget);
    expect(find.text(loc.penalty_replay), findsNothing);

    penalties.answers.add(const PenaltyRefused('too_many_games', limit: 3));
    await tap(tester, find.text(loc.penalty_rematch));
    expect(find.text(loc.penalty_error_limit(3)), findsOneWidget);
    await tap(tester, find.text(loc.penalty_other_opponent));
    expect(location(tester), '/penalty');
    expect(find.byType(PenaltyPoster), findsOneWidget);
  });

  testWidgets('shots and dives in advance for a friend who is away', (
    tester,
  ) async {
    penalties.opponents = const PenaltyOpponents(
      machineLeft: 0,
      friends: [(profile: _friend, isHere: false)],
    );
    await pump(tester, '/penalty');
    expect(find.text(loc.penalty_machine_used), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, loc.penalty_play),
          )
          .onPressed,
      isNull,
    );
    await tap(tester, find.text(_friend.nickname));
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_send));
    for (var i = 0; i < 5; i++) {
      await tap(tester, shoot('left'));
    }
    expect(shoot('left'), findsNothing);
    await tap(tester, find.text(loc.penalty_pre_redo));
    for (var i = 0; i < 5; i++) {
      await tap(tester, shoot('right'));
    }
    await tap(tester, find.text(loc.penalty_pre_next));
    for (var i = 0; i < 5; i++) {
      await tap(tester, dive('middle'));
    }
    penalties.answers
      ..add(Exception('offline'))
      ..add(testPenalty('s1', mode: 'sent', status: 'invited'));
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_send));
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_send));
    expect(penalties.started, hasLength(2));
    final sent = penalties.started.last;
    expect(sent.requestId, penalties.started.first.requestId);
    expect(sent.friendId, 'zsofi');
    expect(sent.shots, List.filled(5, PenaltyDirection.right));
    expect(sent.dives, List.filled(5, PenaltyDirection.middle));
    expect(location(tester), '/penalty/s1');
    expect(find.text(loc.penalty_sent_title), findsOneWidget);
  });

  testWidgets('a live duel starts by itself when the friend accepts', (
    tester,
  ) async {
    penalties
      ..opponents = const PenaltyOpponents(
        machineLeft: 3,
        friends: [(profile: _friend, isHere: true)],
      )
      ..answers.add(testPenalty('l1', mode: 'live', status: 'invited'));
    await pump(tester, '/penalty');
    await tap(tester, find.text(_friend.nickname));
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_live));
    expect(penalties.started.single.shots, isNull);
    expect(find.text(loc.penalty_waiting_title), findsOneWidget);

    penalties.duel = testPenalty(
      'l1',
      mode: 'live',
      current: testTurn(1, isMine: true, msLeft: 13000),
    );
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    await tap(tester, find.text(loc.penalty_hint_say('middle')));
    expect(penalties.hints, [PenaltyDirection.middle]);

    // Nobody chose, so the server did.
    penalties.duel = testPenalty(
      'l1',
      mode: 'live',
      kicks: [testKick(1, isMine: true, shot: 'middle', dive: 'middle')],
      current: testTurn(2, isMine: false, msLeft: 13000),
    );
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text(loc.penalty_saved), findsWidgets);

    penalties.duel = testPenalty(
      'l1',
      mode: 'live',
      status: 'expired',
      kicks: [testKick(1, isMine: true, shot: 'middle', dive: 'middle')],
    );
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text(loc.penalty_interrupted), findsOneWidget);
  });

  testWidgets('a live invitation is accepted, a declined one can be sent', (
    tester,
  ) async {
    penalties.duel = testPenalty(
      'l1',
      mode: 'live',
      status: 'invited',
      isCreator: false,
    );
    await pump(tester, '/penalty/l1');
    penalties.answers.add(
      testPenalty(
        'l1',
        mode: 'live',
        isCreator: false,
        current: testTurn(1, isMine: false, msLeft: 13000),
      ),
    );
    await tap(tester, find.text(loc.penalty_accept));
    expect(penalties.answered, [true]);
    expect(dive('left'), findsOneWidget);

    penalties.duel = testPenalty('l2', mode: 'live', status: 'declined');
    await pump(tester, '/penalty/l2');
    expect(find.text(loc.penalty_declined('Zsófi')), findsOneWidget);
    await tap(tester, find.text(loc.penalty_send_action));
    expect(location(tester), '/penalty/send/zsofi');
  });

  testWidgets('who sent it can watch it afterwards', (tester) async {
    penalties.duel = testPenalty(
      's1',
      mode: 'sent',
      status: 'finished',
      result: 'lost',
      kicks: [testKick(1, isMine: false), testKick(2, isMine: true)],
    );
    await pump(tester, '/penalty/s1');
    expect(find.text(loc.challenges_result_lost('Zsófi')), findsOneWidget);
    await tap(tester, find.text(loc.penalty_replay));
    expect(find.text(loc.penalty_conceded), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text(loc.penalty_goal), findsWidgets);
    await tap(tester, find.text(loc.penalty_skip));
    expect(find.byType(PenaltyScene), findsNothing);
    expect(find.text(loc.challenges_result_lost('Zsófi')), findsOneWidget);

    penalties.duel = null;
    await pump(tester, '/penalty/gone');
    expect(find.text(loc.penalty_not_found), findsOneWidget);
  });

  testWidgets('the result shows every kick of a sudden death', (tester) async {
    penalties.duel = testPenalty(
      'l1',
      mode: 'live',
      status: 'finished',
      result: 'won',
      kicks: [
        for (var turn = 1; turn <= 14; turn++)
          testKick(
            turn,
            isMine: turn.isOdd,
            dive: turn == 14 || turn <= 4 ? 'left' : 'right',
          ),
      ],
    );
    await pump(tester, '/penalty/l1');
    expect(find.text(loc.penalty_score(5, 4)), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(9));
    expect(find.byIcon(Icons.cancel_outlined), findsNWidgets(5));
    expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);
  });

  testWidgets('a diving keeper leaves the middle of the goal', (tester) async {
    penalties.duel = testPenalty(
      's1',
      mode: 'sent',
      status: 'finished',
      result: 'won',
      kicks: [
        testKick(1, isMine: true, shot: 'middle', dive: 'left'),
        testKick(2, isMine: false, shot: 'middle', dive: 'right'),
      ],
    );
    await pump(tester, '/penalty/s1');
    await tap(tester, find.text(loc.penalty_replay));
    Rect keeper() => tester.getRect(
      find.byWidgetPredicate(
        (widget) => widget is PenaltyFigure && widget.pose == PenaltyPose.dive,
      ),
    );
    final middle = tester.getCenter(find.byType(PenaltyScene)).dx;
    expect(keeper().right, lessThan(middle));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(keeper().left, greaterThan(middle));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
  });

  testWidgets('a long name is not broken in the middle in any look', (
    tester,
  ) async {
    const names = ['claude_teszt', 'teszt_bagoly', 'a_name_of_20_letters'];
    penalties.opponents = PenaltyOpponents(
      machineLeft: 3,
      friends: [
        for (final name in names)
          (profile: FriendProfile(id: name, nickname: name), isHere: false),
      ],
    );
    for (final look in AppLook.values) {
      await pump(
        tester,
        '/penalty',
        size: const Size(360, 1400),
        display: DisplaySettings(locale: const Locale('hu'), look: look),
      );
      for (final name in names) {
        final text = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.text(name), matching: find.byType(RichText)),
        );
        final lines = text
            .getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: name.length),
            )
            .map((box) => box.top.round())
            .toSet();
        expect(lines, hasLength(1), reason: '$look $name');
      }
    }
  });

  testWidgets('fits a small phone with large letters', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    penalties
      ..opponents = const PenaltyOpponents(
        machineLeft: 3,
        friends: [(profile: _friend, isHere: true)],
      )
      ..all = [
        testPenalty('p1', mode: 'sent', status: 'invited', isCreator: false),
      ];
    for (final locale in const [Locale('en'), Locale('hu')]) {
      for (final duel in [
        testPenalty(
          'p',
          mode: 'live',
          current: testTurn(1, isMine: true, msLeft: 9000),
        ),
        testPenalty(
          'p',
          status: 'finished',
          result: 'won',
          kicks: [testKick(1, isMine: true)],
        ),
        testPenalty('p', mode: 'live', status: 'invited', isCreator: false),
      ]) {
        penalties.duel = duel;
        for (final path in ['/penalty/p', '/penalty', '/play']) {
          await pump(
            tester,
            path,
            size: const Size(320, 640),
            display: DisplaySettings(locale: locale),
          );
          expect(tester.takeException(), isNull, reason: '$locale $path');
        }
      }
    }
  });
}
