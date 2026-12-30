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
import 'package:tipsterino/src/features/first_players/first_players.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/features/shop/shop.dart';

import '../support/fake_first_players_repository.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_shirts_repository.dart';
import '../support/fake_shop_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeFirstPlayersRepository players;
  late FakeShirtsRepository shirts;
  late FakeShopRepository shop;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    players = FakeFirstPlayersRepository();
    shirts = FakeShirtsRepository();
    shop = FakeShopRepository();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool hasShirts = true,
  }) async {
    tester.view.physicalSize = const Size(1320, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        // Nothing stays from the page before.
        key: UniqueKey(),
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
            (_) async => AppSettings({
              'own_shirt_enabled': hasShirts ? 1 : 0,
              'shop_enabled': 1,
            }),
          ),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile(level: 3)),
          ),
          firstPlayersRepositoryProvider.overrideWithValue(players),
          shirtsRepositoryProvider.overrideWithValue(shirts),
          shopRepositoryProvider.overrideWithValue(shop),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> breakTheIce(WidgetTester tester) async {
    await tester.tap(find.text(loc.og_card_hint));
    await tester.pumpAndSettle();
    for (final hint in [loc.og_ice_0, loc.og_ice_1, loc.og_ice_2]) {
      expect(find.text(hint), findsOneWidget);
      expect(players.opened, isEmpty);
      await tester.tap(find.bySemanticsLabel(loc.og_ice_0).first);
      await tester.pumpAndSettle();
    }
    expect(find.text(loc.og_won_title), findsOneWidget);
  }

  testWidgets('nothing shows without it', (tester) async {
    await open(tester, '/home');
    expect(find.text(loc.og_someone), findsNothing);
    await open(tester, '/profile');
    expect(find.byType(FirstPlayerBadge), findsNothing);
  });

  testWidgets('three taps free the duck, then the shirt is put on', (
    tester,
  ) async {
    players.isNew = true;
    await open(tester, '/home');
    await breakTheIce(tester);
    expect(players.opened, [false]);
    await tester.tap(find.text(loc.og_wear));
    await tester.pumpAndSettle();
    expect(players.opened, [false, true]);
    expect(find.text(loc.og_won_title), findsNothing);
    expect(find.text(loc.og_someone), findsNothing);
  });

  testWidgets('it can be put away, then worn and taken off on the profile', (
    tester,
  ) async {
    players.isNew = true;
    await open(tester, '/home');
    await breakTheIce(tester);
    await tester.tap(find.text(loc.og_later));
    await tester.pumpAndSettle();
    expect(players.opened, [false]);

    shirts.shirts = {'me': ReadyShirt.og.shirt};
    shop.used.add('shirt_og');
    await open(tester, '/profile');
    // In the row of the badges and on the card.
    expect(find.byType(FirstPlayerBadge), findsNWidgets(2));
    expect(find.byType(ShirtPicture), findsOneWidget);
    await tester.tap(find.text(loc.og_badge_hint));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.shirt_remove));
    await tester.pumpAndSettle();
    expect(shop.used, isEmpty);
  });

  testWidgets('without shirts there is only the badge', (tester) async {
    players.isNew = true;
    await open(tester, '/home', hasShirts: false);
    await breakTheIce(tester);
    expect(find.text(loc.og_wear), findsNothing);
    expect(find.text(loc.og_later), findsOneWidget);
  });

  testWidgets('its owner finds the shirt in the shop, without a price', (
    tester,
  ) async {
    shop.prices['shirt_og'] = 1;
    shop.owned.add('shirt_og');
    await open(tester, '/shop');
    await tester.tap(find.byKey(const ValueKey('tab_shirts')));
    await tester.pumpAndSettle();
    expect(find.text(loc.og_not_sold), findsOneWidget);
    await tester.tap(find.text(loc.og_not_sold));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.shop_use));
    await tester.pumpAndSettle();
    expect(shop.used, {'shirt_og'});
  });
}
