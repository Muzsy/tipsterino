import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/card_battle/domain/card_battle.dart';
import 'package:tipsterino/src/features/card_battle/presentation/state/card_battle_providers.dart';
import 'package:tipsterino/src/features/card_battle/presentation/widgets/card_battle_end.dart';
import 'package:tipsterino/src/features/card_battle/presentation/widgets/card_battle_poster.dart';
import 'package:tipsterino/src/features/card_battle/presentation/widgets/club_card_view.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_card_battle_repository.dart';
import '../support/fake_challenges_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeCardBattleRepository games;
  late int isEnabled;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    games = FakeCardBattleRepository();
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
              cardBattleSetting: isEnabled,
              'card_battle_answer_hours': 24,
            }),
          ),
          clockProvider.overrideWith(
            (_) => Stream.value(DateTime.utc(2030, 1, 9, 12)),
          ),
          challengesRepositoryProvider.overrideWithValue(
            FakeChallengesRepository(),
          ),
          cardBattleRepositoryProvider.overrideWithValue(games),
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

  Finder handCard(int number) => find.byWidgetPredicate(
    (widget) => widget is HandCard && widget.card.number == number,
  );

  /// The cards are dealt first.
  Future<void> deal(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
  }

  /// Until the round that has ended was seen.
  Future<void> watch(WidgetTester tester, {bool isLast = false}) async {
    for (final time in [isLast ? 2300 : 900, 1000, 3000]) {
      await tester.pump(Duration(milliseconds: time));
    }
    await settle(tester);
  }

  testWidgets('the poster is there only when it is switched on', (
    tester,
  ) async {
    await pump(tester, '/play', size: const Size(390, 3000));
    await tap(tester, find.byType(CardBattlePoster));
    expect(location(tester), '/card-battle');

    isEnabled = 0;
    await pump(tester, '/play', size: const Size(390, 3000));
    expect(find.byType(CardBattlePoster), findsNothing);
    await pump(tester, '/card-battle');
    expect(location(tester), '/home');
  });

  testWidgets('a whole round against the machine', (tester) async {
    games.replies.add(testCardBattle('b', turn: testCardTurn(1)));
    await pump(tester, '/card-battle');
    await tap(tester, find.text('NB I'));
    await tap(tester, find.widgetWithText(FilledButton, loc.penalty_play));
    expect(games.started.single, (
      friendId: null,
      leagueId: 271,
      rematchOf: null,
    ));
    expect(location(tester), '/card-battle/b');
    expect(find.text(loc.card_battle_deal_text), findsOneWidget);
    await deal(tester);
    expect(find.text(loc.card_battle_pick_card), findsOneWidget);

    await tap(tester, handCard(1));
    games.replies.add(
      testCardBattle(
        'b',
        cards: testHand(laid: {1: 1}),
        rounds: [testCardRound(1, winner: 'me')],
        turn: testCardTurn(2, isMine: false),
      ),
    );
    await tap(tester, find.widgetWithText(FilledButton, '41'));
    expect(games.played.single, (round: 1, number: 1, topic: CardTopic.goals));
    // Nothing is given away before the cards are turned.
    expect(find.text(loc.penalty_score(0, 0)), findsOneWidget);
    expect(find.text('Everton'), findsNothing);
    await watch(tester);
    expect(find.text(loc.penalty_score(1, 0)), findsOneWidget);
    expect(handCard(1), findsNothing);
    expect(handCard(2), findsOneWidget);
  });

  testWidgets('the topic of the other one is answered with a card', (
    tester,
  ) async {
    games.battle = testCardBattle(
      'b',
      cards: testHand(laid: {1: 1}),
      rounds: [
        testCardRound(1, winner: 'draw'),
        testCardRound(2, topic: 'form', isMine: false, value: 2),
      ],
      turn: testCardTurn(2, value: 2),
    );
    await pump(tester, '/card-battle/b');
    expect(
      find.widgetWithText(FilledButton, loc.card_battle_choose),
      findsOneWidget,
    );
    expect(find.text('+2'), findsOneWidget);
    await tap(tester, handCard(2));
    games.replies.add(Exception('offline'));
    await tap(tester, find.text(loc.card_battle_lay('Liverpool')));
    expect(find.text(loc.unknown_error_try_again), findsOneWidget);
    // It can be laid again.
    games.replies.add(games.battle!);
    await tap(tester, find.text(loc.card_battle_lay('Liverpool')));
    expect(games.played, hasLength(2));
    expect(games.played.last, (round: 2, number: 2, topic: null));
  });

  testWidgets('a card that loses stays on the table', (tester) async {
    final first = testCardRound(1, winner: 'me');
    games.battle = testCardBattle(
      'b',
      cards: testHand(laid: {1: 1}),
      rounds: [
        first,
        testCardRound(2, topic: 'form', isMine: false),
      ],
      turn: testCardTurn(2),
    );
    await pump(tester, '/card-battle/b');
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tap(tester, handCard(2));
    games.replies.add(
      testCardBattle(
        'b',
        cards: testHand(laid: {1: 1, 2: 2}),
        rounds: [
          first,
          testCardRound(2, topic: 'form', isMine: false, winner: 'me'),
        ],
        turn: testCardTurn(3),
      ),
    );
    await tap(tester, find.text(loc.card_battle_lay('Liverpool')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 900));
    final card = find.widgetWithText(ClubCardView, 'Everton');
    final place = tester.getCenter(card);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text(loc.card_battle_yours), findsWidgets);
    expect((tester.getCenter(card) - place).distance, lessThan(5));
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
  });

  testWidgets('the name of the game fits beside the last round', (
    tester,
  ) async {
    final hu = AppLocalizationsHu();
    for (final look in AppLook.values) {
      games.battle = testCardBattle(
        'b',
        cards: testHand(laid: {1: 1, 2: 2, 3: 3, 4: 4}),
        rounds: [
          for (var i = 1; i <= 4; i++) testCardRound(i, winner: 'draw'),
          testCardRound(5, topic: 'place'),
        ],
      );
      await pump(
        tester,
        '/card-battle/b',
        look: look,
        locale: const Locale('hu'),
        size: const Size(360, 600),
      );
      expect(find.text(hu.card_battle_round(5)), findsOneWidget);
      final title = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.text(hu.card_battle_title),
          matching: find.byType(RichText),
        ),
      );
      expect(title.didExceedMaxLines, isFalse, reason: look.name);
    }
  });

  testWidgets('a topic can be said only once', (tester) async {
    games.battle = testCardBattle(
      'b',
      cards: testHand(laid: {1: 1, 2: 2}),
      rounds: [
        testCardRound(1, winner: 'me'),
        testCardRound(2, topic: 'form', isMine: false, winner: 'other'),
      ],
      turn: testCardTurn(3),
    );
    await pump(tester, '/card-battle/b');
    await tap(tester, handCard(3));
    expect(find.text(loc.card_battle_used), findsOneWidget);
    await tester.tap(find.text(loc.card_battle_used));
    await settle(tester);
    expect(games.played, isEmpty);
  });

  testWidgets('the time lays the chosen card', (tester) async {
    games.battle = testCardBattle(
      'b',
      mode: 'friend',
      isLive: true,
      cards: testHand(laid: {1: 1}),
      rounds: [
        testCardRound(1, winner: 'me'),
        testCardRound(2, topic: 'form', isMine: false),
      ],
      turn: testCardTurn(2, msLeft: 5000),
    );
    await pump(tester, '/card-battle/b');
    await tap(tester, handCard(3));
    games.replies.add(games.battle!);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(games.played.single, (round: 2, number: 3, topic: null));
    await pump(tester, '/play');
  });

  testWidgets('an invitation is accepted, then the cards come', (tester) async {
    games.battle = testCardBattle(
      'b',
      mode: 'friend',
      isCreator: false,
      hasJoined: false,
      cards: const [],
    );
    games.all = [games.battle!];
    await pump(tester, '/play', size: const Size(390, 3000));
    await tap(tester, find.text(loc.card_battle_play));
    expect(find.text(loc.card_battle_invited('Zsófi')), findsOneWidget);
    games.replies.add(
      testCardBattle(
        'b',
        mode: 'friend',
        isCreator: false,
        rounds: [testCardRound(1, isMine: false)],
        turn: testCardTurn(1),
      ),
    );
    await tap(tester, find.text(loc.more_less_accept));
    expect(games.answered, [true]);
    await deal(tester);
    expect(
      find.widgetWithText(FilledButton, loc.card_battle_choose),
      findsOneWidget,
    );
  });

  testWidgets('whoever waits for a friend can begin alone', (tester) async {
    games.battle = testCardBattle(
      'b',
      mode: 'friend',
      status: 'invited',
      hasJoined: false,
      cards: const [],
    );
    await pump(tester, '/card-battle/b');
    games.replies.add(
      testCardBattle(
        'b',
        mode: 'friend',
        hasJoined: false,
        turn: testCardTurn(1),
      ),
    );
    await tap(tester, find.text(loc.card_battle_begin));
    await deal(tester);
    await tap(tester, handCard(1));
    games.replies.add(
      testCardBattle(
        'b',
        mode: 'friend',
        hasJoined: false,
        cards: testHand(laid: {1: 1}),
        rounds: [testCardRound(1)],
        turn: testCardTurn(1, isMine: false),
      ),
    );
    await tap(tester, find.widgetWithText(FilledButton, '41'));
    expect(find.text(loc.card_battle_sent_title('Zsófi')), findsOneWidget);
    await pump(tester, '/play');
  });

  testWidgets('what the friend has answered is shown first', (tester) async {
    games.battle = testCardBattle(
      'b',
      mode: 'friend',
      cards: testHand(laid: {1: 1}),
      rounds: [
        testCardRound(1, winner: 'other'),
        testCardRound(2, topic: 'form', isMine: false),
      ],
      turn: testCardTurn(2),
    );
    await pump(tester, '/card-battle/b');
    expect(find.text(loc.penalty_score(0, 0)), findsOneWidget);
    await watch(tester);
    expect(find.text(loc.penalty_score(0, 1)), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, loc.card_battle_choose),
      findsOneWidget,
    );
  });

  testWidgets('the last round turns itself, then comes the result', (
    tester,
  ) async {
    final rounds = [
      testCardRound(1, winner: 'me'),
      testCardRound(2, isMine: false, winner: 'other'),
      testCardRound(3, topic: 'form', winner: 'me'),
    ];
    games.battle = testCardBattle(
      'b',
      cards: testHand(laid: {1: 1, 2: 2, 3: 3}),
      rounds: [
        ...rounds,
        testCardRound(4, topic: 'form', isMine: false),
      ],
      turn: testCardTurn(4),
    );
    await pump(tester, '/card-battle/b');
    await tap(tester, handCard(4));
    games.replies.add(
      testCardBattle(
        'b',
        status: 'finished',
        result: 'won',
        xp: 5,
        cards: testHand(laid: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5}),
        rounds: [
          ...rounds,
          testCardRound(4, topic: 'form', isMine: false, winner: 'other'),
          testCardRound(5, topic: 'place', isMine: false, winner: 'me'),
        ],
      ),
    );
    await tap(tester, find.text(loc.card_battle_lay('Gladbach')));
    await watch(tester);
    expect(find.text(loc.card_battle_one_left), findsOneWidget);
    expect(find.byType(CardBattleEnd), findsNothing);
    await watch(tester, isLast: true);
    expect(find.byType(CardBattleEnd), findsOneWidget);
    expect(find.text(loc.penalty_score(3, 2)), findsWidgets);
    expect(find.text(loc.badges_xp(5)), findsOneWidget);

    games.replies.add(testCardBattle('c', turn: testCardTurn(1)));
    await tap(tester, find.text(loc.more_less_rematch));
    expect(games.started.single.rematchOf, 'b');
    expect(location(tester), '/card-battle/c');
    await deal(tester);
  });

  /// The tallest state: five cards, a topic to say, in a live game.
  CardBattle full({bool isPrevious = false}) => testCardBattle(
    'b',
    mode: 'friend',
    isLive: true,
    isPrevious: isPrevious,
    turn: testCardTurn(1, msLeft: 15000),
  );

  for (final (look, language) in [
    for (final look in AppLook.values) ...[(look, 'hu'), (look, 'en')],
  ]) {
    testWidgets('${look.name}: nothing to scroll for in $language', (
      tester,
    ) async {
      final states = [
        full(),
        for (final topic in CardTopic.values)
          testCardBattle(
            'b',
            mode: 'friend',
            isLive: true,
            rounds: [testCardRound(1, topic: topic.name, isMine: false)],
            turn: testCardTurn(1, msLeft: 15000),
          ),
        testCardBattle(
          'b',
          mode: 'friend',
          isCreator: false,
          hasJoined: false,
          cards: const [],
        ),
      ];
      for (final size in const [
        Size(390, 844),
        Size(390, 664),
        Size(375, 600),
      ]) {
        for (final (index, state) in states.indexed) {
          games.battle = state;
          await pump(
            tester,
            '/card-battle/b',
            look: look,
            locale: Locale(language),
            size: size,
          );
          await deal(tester);
          final page = tester.state<ScrollableState>(
            find.byType(Scrollable).last,
          );
          expect(page.position.maxScrollExtent, 0, reason: '$size, $index');
        }
      }
      await pump(tester, '/play');
    });
  }

  for (final look in AppLook.values) {
    testWidgets('${look.name}: fits on a small phone in Hungarian', (
      tester,
    ) async {
      games.battle = full(isPrevious: true);
      for (final path in ['/card-battle/b', '/card-battle']) {
        await pump(
          tester,
          path,
          look: look,
          locale: const Locale('hu'),
          size: const Size(320, 640),
        );
        await deal(tester);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
