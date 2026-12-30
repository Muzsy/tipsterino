import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/domain/ticket.dart';
import 'package:tipsterino/src/features/bets/presentation/state/tickets_providers.dart';
import 'package:tipsterino/src/features/challenges/presentation/screens/challenge_screen.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/friends/domain/avatar_head.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/gifts/domain/gift.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/profile/presentation/screens/profile_screen.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/presentation/screens/shop_screen.dart';
import 'package:tipsterino/src/features/shop/presentation/shop_colors.dart';
import 'package:tipsterino/src/features/shop/presentation/shop_labels.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/duck_splash.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/shop_item_sheet.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/shop_preview.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/features/teams/presentation/state/teams_providers.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_hats_repository.dart';
import '../support/fake_shop_repository.dart';
import '../support/fake_teams_repository.dart';
import '../support/fake_tickets_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeShopRepository shop;
  late FakeChallengesRepository challenges;
  late FakeTeamsRepository teams;
  late Map<String, int> settings;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    shop = FakeShopRepository();
    challenges = FakeChallengesRepository();
    teams = FakeTeamsRepository();
    settings = {'shop_enabled': 1, 'teams_enabled': 1};
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    Size size = const Size(1800, 6000),
    bool hasMotion = false,
  }) async {
    // The celebrations on the shelves never stop.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: !hasMotion);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = size;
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
          appSettingsProvider.overrideWith((_) async => AppSettings(settings)),
          clockProvider.overrideWith(
            (_) => Stream.value(DateTime.utc(2030, 1, 11)),
          ),
          challengesRepositoryProvider.overrideWithValue(challenges),
          shopRepositoryProvider.overrideWithValue(shop),
          teamsRepositoryProvider.overrideWithValue(teams),
          ticketProvider.overrideWith(
            (_, id) async => testTicket(id, status: TicketStatus.lost),
          ),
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

  Future<void> openShelf(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(ValueKey('tab_$name')));
    await tester.pumpAndSettle();
  }

  testWidgets('something is bought, used and taken off', (tester) async {
    await open(tester, '/shop');
    expect(find.text('12 TippDucks'), findsOneWidget);
    await openShelf(tester, 'emoji');
    // The unknown product of a newer server is left out.
    expect(find.byType(ShopPreview), findsOneWidget);
    // What is sold is seen before it is opened.
    expect(find.bySemanticsLabel(loc.emoji_laugh), findsOneWidget);
    await openShelf(tester, 'challenge');
    expect(find.byType(ShopPreview), findsNWidgets(2));

    await tap(tester, 'Night match');
    await tap(tester, loc.shop_buy(loc.shop_points(10)));
    expect(shop.used, {'card_night'});
    expect(find.text('2 TippDucks'), findsOneWidget);
    await tap(tester, loc.shop_take_off);
    expect(shop.used, isEmpty);
    await tap(tester, loc.shop_use);
    expect(shop.used, {'card_night'});
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.text(loc.shop_used), findsOneWidget);

    // Too expensive now.
    await tap(tester, 'Confetti');
    expect(find.text(loc.shop_missing(loc.shop_points(8))), findsOneWidget);
    await tap(tester, loc.shop_buy(loc.shop_points(10)));
    expect(shop.owned, {'card_night'});
  });

  testWidgets('ducks fly when something is bought, and a tap skips them', (
    tester,
  ) async {
    // The confetti on the shelf never settles.
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    shop.balance = 30;
    await open(tester, '/shop', hasMotion: true);
    await tester.tap(find.byKey(const ValueKey('tab_challenge')));
    await settle();
    Future<void> buy(String name, int price) async {
      await tester.tap(find.text(name));
      await settle();
      await tester.tap(find.text(loc.shop_buy(loc.shop_points(price))));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
    }

    await buy('Night match', 10);
    expect(find.byType(DuckSplash), findsOneWidget);
    // What was bought is shown after them.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(loc.shop_take_off), findsNothing);
    await tester.tap(find.byType(DuckSplash));
    await settle();
    expect(find.byType(DuckSplash), findsNothing);
    expect(find.text(loc.shop_take_off), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await settle();

    // They leave by themselves too.
    await buy('Confetti', 10);
    expect(find.byType(DuckSplash), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await settle();
    expect(find.byType(DuckSplash), findsNothing);
    expect(find.text(loc.shop_take_off), findsOneWidget);
  });

  testWidgets('without animations nothing flies', (tester) async {
    await open(tester, '/shop');
    await openShelf(tester, 'challenge');
    await tap(tester, 'Night match');
    await tester.tap(find.text(loc.shop_buy(loc.shop_points(10))));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(DuckSplash), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.text(loc.shop_take_off), findsOneWidget);
  });

  testWidgets('a new price has to be seen first', (tester) async {
    await open(tester, '/shop');
    await openShelf(tester, 'emoji');
    await tap(tester, loc.shop_emoji_joy);
    shop.prices['emoji_joy'] = 7;
    await tap(tester, loc.shop_buy(loc.shop_points(5)));
    expect(find.text(loc.shop_price_changed), findsOneWidget);
    expect(shop.balance, 12);
    await tap(tester, loc.shop_buy(loc.shop_points(7)));
    expect(find.text(loc.shop_emoji_owned), findsOneWidget);
  });

  testWidgets('the profile leads to the shop', (tester) async {
    await open(tester, '/profile');
    await tap(tester, loc.shop_title);
    expect(find.byType(ShopScreen), findsOneWidget);
  });

  testWidgets('penalty duels are counted only when they can be played', (
    tester,
  ) async {
    await open(tester, '/shop');
    expect(find.text(loc.shop_week_penalties(2, 3)), findsNothing);
    shop.penalties = 2;
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/shop');
    expect(find.text(loc.shop_week_penalties(2, 3)), findsOneWidget);
  });

  testWidgets('an unreachable shop can be loaded again', (tester) async {
    shop.fails = true;
    await open(tester, '/shop');
    shop.fails = false;
    await tap(tester, loc.common_retry);
    expect(find.text('12 TippDucks'), findsOneWidget);
  });

  testWidgets('switched off, it is nowhere', (tester) async {
    challenges.closed = [
      testChallenge('c1', status: 'finished', result: 'won'),
    ];
    shop.rewards['challenge c1'] = 2;
    settings['shop_enabled'] = 0;
    await open(tester, '/shop');
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(loc.shop_title), findsNothing);
    GoRouter.of(
      tester.element(find.byType(Scaffold).first),
    ).go('/challenges/c1');
    await tester.pumpAndSettle();
    expect(find.byType(ChallengeScreen), findsOneWidget);
    expect(find.byType(ChallengeEmoji), findsNothing);
    expect(find.text('+${loc.shop_points(2)}'), findsNothing);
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
          'their_phrase': 'match_1',
        },
      ),
    ];
    shop
      ..rewards['challenge c1'] = 2
      ..owned.add('emoji_joy');
    await open(tester, '/challenges/c1');

    final box = tester.widget<StyledHeroBox>(find.byType(StyledHeroBox));
    expect(box.card, ShopProduct.cardDerby);
    expect(box.celebration, ShopProduct.celebrationFireworks);
    expect(find.bySemanticsLabel(loc.emoji_red_card), findsOneWidget);
    // The free ones and those of the pack, but nothing that is not bought.
    expect(find.byTooltip(loc.emoji_wink), findsOneWidget);
    expect(find.byTooltip(loc.emoji_red_card), findsNothing);
    await tester.tap(find.byTooltip(loc.emoji_laugh));
    await tester.pumpAndSettle();
    expect(shop.emoji.single, (challengeId: 'c1', emoji: ShopEmoji.laugh));

    await tap(tester, '+${loc.shop_points(2)}');
    expect(find.byType(ShopScreen), findsOneWidget);
  });

  testWidgets('a ticket is rescued once', (tester) async {
    settings['ticket_rescue_enabled'] = 1;
    shop
      ..balance = 31
      ..ticketRescue = {
        'status': 'available',
        'payout': 200,
        'price': 30,
        'balance': 31,
        'ends_at': '2030-01-17T18:00:00+00:00',
        'next_at': null,
      };
    await open(tester, '/bets/t1');
    await tap(tester, loc.rescue_button(loc.shop_points(30)));
    await tap(tester, 'Cancel');
    expect(shop.balance, 31);
    await tap(tester, loc.rescue_button(loc.shop_points(30)));
    await tap(tester, loc.rescue_confirm);
    expect(shop.balance, 1);
    expect(find.text(loc.rescue_used('200 TippCoins')), findsOneWidget);
    expect(find.text(loc.rescue_button(loc.shop_points(30))), findsNothing);
  });

  testWidgets('a ticket cannot be rescued without enough points', (
    tester,
  ) async {
    settings['ticket_rescue_enabled'] = 1;
    shop.ticketRescue = {
      'status': 'available',
      'payout': 200,
      'price': 30,
      'balance': 12,
    };
    await open(tester, '/bets/t1');
    expect(
      find.textContaining(loc.shop_missing(loc.shop_points(18))),
      findsOneWidget,
    );
    await tap(tester, loc.rescue_button(loc.shop_points(30)));
    expect(find.text(loc.rescue_confirm), findsNothing);
  });

  testWidgets('no rescue while it is switched off', (tester) async {
    shop.ticketRescue = {'status': 'waiting'};
    await open(tester, '/bets/t1');
    expect(find.text(loc.rescue_title), findsNothing);
  });

  testWidgets('only the captain changes the crest of the team', (tester) async {
    shop
      ..isCaptain = false
      ..prices['crest_paw'] = 10;
    await open(tester, '/shop');
    await openShelf(tester, 'team');
    await tap(tester, 'Paw');
    await tap(tester, loc.shop_buy(loc.shop_points(10)));
    expect(find.text(loc.shop_crest_captain), findsOneWidget);
    expect(find.text(loc.shop_take_off), findsNothing);
  });

  testWidgets('both crests are on the match of the team', (tester) async {
    teams
      ..team = testTeam(crest: 'crest_paw')
      ..match = testTeamMatch(opponentCrest: 'crest_from_the_future');
    await open(tester, '/team');
    final crests = tester.widgetList<TeamCrest>(find.byType(TeamCrest));
    expect(crests.map((crest) => crest.crest), [ShopProduct.crestPaw, null]);
  });

  test('text can be read on every challenge card and celebration', () {
    final cards = ShopProduct.values.where(
      (product) =>
          product.kind == ShopItemKind.challengeCard ||
          // A scene has nothing written on it.
          (product.kind == ShopItemKind.celebration &&
              !CelebrationScene.has(product)),
    );
    for (final card in cards) {
      final colors = CardColors.of(card)!;
      for (final text in [colors.onBack, colors.figure]) {
        for (final back in colors.back) {
          final lights = [text.computeLuminance(), back.computeLuminance()]
            ..sort();
          expect(
            (lights.last + 0.05) / (lights.first + 0.05),
            greaterThanOrEqualTo(4.5),
            reason: '$card',
          );
        }
      }
    }
  });

  test('every crest has its own colours', () {
    final crests = ShopProduct.values.where(
      (product) => product.kind == ShopItemKind.teamCrest,
    );
    expect(crests.map(crestColors).toSet(), hasLength(crests.length));
    expect(crests.map(crestColors), isNot(contains(null)));
  });

  testWidgets('a shirt is bought and worn', (tester) async {
    shop
      ..balance = 20
      ..prices['shirt_tiger'] = 20;
    await open(tester, '/shop');
    await openShelf(tester, 'shirts');
    await tap(tester, 'Tiger stripes');
    await tap(tester, loc.shop_buy(loc.shop_points(20)));
    expect(shop.used, {'shirt_tiger'});
    expect(find.text(loc.shop_take_off), findsOneWidget);
  });

  test('every shirt of the shop can be drawn', () {
    final products = ShopProduct.values.where(
      (product) => product.kind == ShopItemKind.shirt,
    );
    expect(
      products.map((product) => product.code).toSet(),
      ReadyShirt.values.map((ready) => ready.code).toSet(),
    );
  });

  test('every emoji and animal has its picture', () {
    for (final emoji in ShopEmoji.values) {
      expect(File('assets/emoji/${emoji.code}.svg').existsSync(), isTrue);
      expect(ShopEmoji.ofMessage(emoji.message), emoji);
    }
    expect(ShopEmoji.ofMessage(':joy_9:'), isNull);
    expect(Directory('assets/crests').listSync(), hasLength(11));
  });

  test('every hat, card and scene has its picture', () {
    final hats = ShopProduct.values.where(
      (product) => product.kind == ShopItemKind.hat,
    );
    expect(
      hats.map((product) => product.code).toSet(),
      Hat.values.map((hat) => hat.code).toSet(),
    );
    final pictures = [
      for (final hat in Hat.values) 'hats/${hat.name}',
      for (final product in ShopProduct.values)
        if (CardColors.of(product)?.picture case final name?) 'cards/$name',
    ];
    for (final picture in pictures) {
      for (final size in ['', '_small']) {
        expect(
          File('assets/shop/$picture$size.webp').existsSync(),
          isTrue,
          reason: '$picture$size',
        );
      }
    }
    for (final season in ShopSeason.values) {
      expect(CardColors.of(season.card)?.picture, isNotNull);
    }
  });

  void sellSnow() {
    shop
      ..prices.addAll({'hat_bobble': 10, 'card_snow': 10, 'hat_cap': 10})
      ..seasons.addAll({'hat_bobble': 'snow', 'card_snow': 'snow'})
      ..fresh.add('hat_cap')
      ..season = {'code': 'snow', 'ends_on': '2027-01-31'}
      ..nextSeason = {'code': 'carnival', 'starts_on': '2027-02-01'};
  }

  testWidgets('a collection is sold with its last day', (tester) async {
    sellSnow();
    await open(tester, '/shop');
    expect(find.text('Available until January 31'), findsOneWidget);
    expect(find.text(loc.shop_season_again), findsOneWidget);
    expect(find.byType(ShopPreview), findsNWidgets(3));

    await tap(tester, loc.shop_hat_bobble);
    expect(
      find.text(loc.shop_season_item('Available until January 31')),
      findsOneWidget,
    );
    await tap(tester, loc.shop_buy(loc.shop_points(10)));
    expect(shop.used, {'hat_bobble'});
    expect(find.text(loc.shop_season_kept), findsOneWidget);
  });

  testWidgets('after a collection its things stay with the owner', (
    tester,
  ) async {
    sellSnow();
    shop
      ..season = null
      ..prices.remove('card_snow')
      ..owned.add('hat_bobble')
      ..unsold.add('hat_bobble');
    await open(tester, '/shop');
    expect(find.text(loc.shop_season_again), findsNothing);
    expect(find.text(loc.shop_season_next('February 1')), findsOneWidget);
    expect(find.text(loc.shop_hat_bobble), findsNothing);

    await openShelf(tester, 'hats');
    await tap(tester, loc.shop_hat_bobble);
    expect(find.text(loc.shop_season_over), findsOneWidget);
    await tap(tester, loc.shop_use);
    expect(shop.used, {'hat_bobble'});
  });

  testWidgets('a collection of a newer server is left out', (tester) async {
    shop
      ..season = {'code': 'future', 'ends_on': '2027-03-31'}
      ..nextSeason = {'code': 'future_too', 'starts_on': '2027-04-01'};
    await open(tester, '/shop');
    expect(find.text('12 TippDucks'), findsOneWidget);
    expect(find.text(loc.shop_season_again), findsNothing);
  });

  test('the last day is written right in Hungarian', () {
    final hungarian = AppLocalizationsHu();
    expect(hungarian.shopUntil(DateTime(2027, 1, 31)), 'Január 31-ig kapható');
    expect(hungarian.shopUntil(DateTime(2027, 11)), 'November 1-jéig kapható');
  });

  testWidgets('a celebration that is a scene plays over the score', (
    tester,
  ) async {
    challenges.closed = [
      testChallenge(
        'c1',
        status: 'finished',
        result: 'won',
        style: {
          'card': 'card_snow',
          'celebration': 'celebration_ducks',
          'my_phrase': null,
          'their_phrase': 'duck_1',
        },
      ),
    ];
    await open(tester, '/challenges/c1');
    expect(find.byType(CelebrationScene), findsOneWidget);
    final box = tester.widget<StyledHeroBox>(find.byType(StyledHeroBox));
    expect(box.card, ShopProduct.cardSnow);
    expect(box.celebration, isNull);
    expect(find.bySemanticsLabel(loc.emoji_duck_laugh), findsOneWidget);
  });

  testWidgets('a hat is seen on every avatar of its owner', (tester) async {
    final hats = FakeHatsRepository()..worn = {'friend': Hat.crown};
    Future<void> show(FriendProfile profile, double radius) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            hatsRepositoryProvider.overrideWithValue(hats),
            appSettingsProvider.overrideWith(
              (_) async => AppSettings(settings),
            ),
            supabaseConfigProvider.overrideWithValue(
              const SupabaseConfiguration(isConfigured: false),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.of(AppLook.stickers, Brightness.light),
            home: Center(
              child: ProfileAvatar(profile: profile, radius: radius),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    const friend = FriendProfile(id: 'friend', nickname: 'Friend');
    await show(friend, 20);
    expect(tester.widget<HatPicture>(find.byType(HatPicture)).hat, Hat.crown);
    // It takes as much place as without a hat.
    expect(tester.getSize(find.byType(ProfileAvatar)), const Size(40, 40));
    await show(friend, 48);
    expect(tester.getSize(find.byType(ProfileAvatar)), const Size(96, 96));
    await show(const FriendProfile(id: 'other', nickname: 'Other'), 20);
    expect(find.byType(HatPicture), findsNothing);
    settings['shop_enabled'] = 0;
    await show(friend, 20);
    expect(find.byType(HatPicture), findsNothing);
  });

  testWidgets('a celebration in the shop never stops', (tester) async {
    shop.prices
      ..clear()
      ..['celebration_confetti'] = 10
      ..['celebration_ducks'] = 10;
    await open(tester, '/shop', size: const Size(1200, 2000), hasMotion: true);
    await tester.tap(find.byKey(const ValueKey('tab_challenge')));
    await tester.pump(const Duration(minutes: 5));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });

  test('there is a drawing without a hat for every avatar that needs one', () {
    for (final look in AppLook.values) {
      for (final key in [
        ...ProfileAvatar.keys,
        for (final gift in Gift.values)
          if (gift.kind == GiftKind.avatar) gift.code,
      ]) {
        final gift = Gift.avatarOf(key);
        final asset = gift == null
            ? look.avatarAsset(key)
            : 'assets/gifts/${gift.name}.svg';
        expect(
          File(asset.replaceFirst('.svg', '_bare.svg')).existsSync(),
          hatSeatOf(look, key).isBare,
          reason: '$look $key',
        );
      }
    }
  });

  testWidgets('only what is sold is shown when it is bought', (tester) async {
    shop.prices.addAll({'hat_cap': 10, 'shirt_melon': 20});
    await open(tester, '/shop');
    Finder shown(Type type) => find.descendant(
      of: find.byType(ShopItemSheet),
      matching: find.byType(type),
    );
    await openShelf(tester, 'hats');
    await tester.tap(find.byType(ShopPreview));
    await tester.pumpAndSettle();
    expect(shown(HatPicture), findsOneWidget);
    expect(shown(ShirtPicture), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await openShelf(tester, 'shirts');
    await tester.tap(find.byType(ShopPreview));
    await tester.pumpAndSettle();
    expect(shown(ShirtPicture), findsOneWidget);
    expect(shown(ProfileAvatar), findsNothing);
  });

  testWidgets('large text fits in the shop', (tester) async {
    sellSnow();
    shop.prices.addAll({'card_derby': 10, 'crest_paw': 15, 'crest_fire': 15});
    await open(tester, '/shop', size: const Size(1080, 24000));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    for (final shelf in ['now', 'hats', 'challenge', 'emoji', 'team']) {
      await openShelf(tester, shelf);
      expect(find.byType(ShopPreview), findsWidgets);
    }
  });

  test('what a newer server sends is skipped', () {
    final style = ChallengeStyle.fromMap({
      'card': 'card_future',
      'celebration': null,
      'my_phrase': 'future_9',
      'their_phrase': 'free_1',
    });
    expect(style.card, isNull);
    expect(style.myEmoji, isNull);
    expect(style.theirEmoji, ShopEmoji.wink);
  });
}
