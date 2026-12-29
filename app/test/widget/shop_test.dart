import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/challenge_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/screens/profile_screen.dart';
import 'package:tipsterino/src/features/shop/presentation/screens/shop_screen.dart';
import 'package:tipsterino/src/features/shop/shop.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_shop_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeShopRepository shop;
  late FakeChallengesRepository challenges;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    shop = FakeShopRepository();
    challenges = FakeChallengesRepository();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    int enabled = 1,
  }) async {
    tester.view.physicalSize = const Size(1800, 6000);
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
          currentUserIdProvider.overrideWithValue('me'),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'shop_enabled': enabled}),
          ),
          clockProvider.overrideWith(
            (_) => Stream.value(DateTime.utc(2030, 1, 11)),
          ),
          challengesRepositoryProvider.overrideWithValue(challenges),
          shopRepositoryProvider.overrideWithValue(shop),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('something is bought, used and taken off', (tester) async {
    await open(tester, '/shop');
    expect(find.text('12 high fives'), findsOneWidget);
    // The unknown product of a newer server is left out.
    expect(find.byType(ListTile), findsNWidgets(3));

    await tap(tester, 'Night match');
    await tap(tester, loc.shop_buy(10));
    expect(shop.used, {'card_night'});
    expect(find.text('2 high fives'), findsOneWidget);
    await tap(tester, loc.shop_take_off);
    expect(shop.used, isEmpty);
    await tap(tester, loc.shop_use);
    expect(shop.used, {'card_night'});
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.text(loc.shop_used), findsOneWidget);

    // Too expensive now.
    await tap(tester, 'Confetti');
    expect(find.text(loc.shop_missing(8)), findsOneWidget);
    await tap(tester, loc.shop_buy(10));
    expect(shop.owned, {'card_night'});
  });

  testWidgets('a new price has to be seen first', (tester) async {
    await open(tester, '/shop');
    await tap(tester, 'Banter');
    expect(find.text(loc.phrase_banter_2), findsOneWidget);
    shop.prices['phrases_banter'] = 7;
    await tap(tester, loc.shop_buy(5));
    expect(find.text(loc.shop_price_changed), findsOneWidget);
    expect(shop.balance, 12);
    await tap(tester, loc.shop_buy(7));
    expect(find.text(loc.shop_phrases_owned), findsOneWidget);
  });

  testWidgets('the profile leads to the shop', (tester) async {
    await open(tester, '/profile');
    await tap(tester, loc.shop_title);
    expect(find.byType(ShopScreen), findsOneWidget);
  });

  testWidgets('an unreachable shop can be loaded again', (tester) async {
    shop.fails = true;
    await open(tester, '/shop');
    shop.fails = false;
    await tap(tester, loc.common_retry);
    expect(find.text('12 high fives'), findsOneWidget);
  });

  testWidgets('switched off, it is nowhere', (tester) async {
    challenges.closed = [
      testChallenge('c1', status: 'finished', result: 'won'),
    ];
    shop.rewards['challenge c1'] = 2;
    await open(tester, '/shop', enabled: 0);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(loc.shop_title), findsNothing);
    GoRouter.of(
      tester.element(find.byType(Scaffold).first),
    ).go('/challenges/c1');
    await tester.pumpAndSettle();
    expect(find.byType(ChallengeScreen), findsOneWidget);
    expect(find.byType(ChallengePhrases), findsNothing);
    expect(find.text(loc.shop_reward(2)), findsNothing);
  });

  testWidgets('a finished challenge shows the points and what was bought', (
    tester,
  ) async {
    challenges.closed = [
      testChallenge(
        'c1',
        status: 'finished',
        result: 'won',
        style: {
          'card': 'card_derby',
          'celebration': 'celebration_fireworks',
          'my_phrase': null,
          'their_phrase': 'praise_1',
        },
      ),
    ];
    shop
      ..rewards['challenge c1'] = 2
      ..owned.add('phrases_banter');
    await open(tester, '/challenges/c1');

    final box = tester.widget<StyledHeroBox>(find.byType(StyledHeroBox));
    expect(box.card, ShopProduct.cardDerby);
    expect(box.celebration, ShopProduct.celebrationFireworks);
    expect(
      find.textContaining(loc.phrase_praise_1, findRichText: true),
      findsOneWidget,
    );
    // The free ones and those of the pack, but nothing that is not bought.
    expect(find.text(loc.phrase_free_1), findsOneWidget);
    expect(find.text(loc.phrase_fans_1), findsNothing);
    await tap(tester, loc.phrase_banter_1);
    expect(shop.phrases.single, (
      challengeId: 'c1',
      phrase: ChallengePhrase.banter1,
    ));

    await tap(tester, loc.shop_reward(2));
    expect(find.byType(ShopScreen), findsOneWidget);
  });

  test('what a newer server sends is skipped', () {
    final style = ChallengeStyle.fromMap({
      'card': 'card_future',
      'celebration': null,
      'my_phrase': 'future_9',
      'their_phrase': 'free_1',
    });
    expect(style.card, isNull);
    expect(style.myPhrase, isNull);
    expect(style.theirPhrase, ChallengePhrase.free1);
  });
}
