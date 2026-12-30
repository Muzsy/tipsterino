import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/changing_room/domain/outfit.dart';
import 'package:tipsterino/src/features/changing_room/presentation/widgets/shelf_item.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/hats/hats.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';

import '../support/fake_hats_repository.dart';
import '../support/fake_level_looks_repository.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_shirts_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeProfileRepository profiles;
  late FakeShirtsRepository shirts;
  late FakeLevelLooksRepository looks;
  late FakeHatsRepository hats;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    profiles = FakeProfileRepository(testProfile(level: 6, avatarKey: 'fox'));
    shirts = FakeShirtsRepository()
      ..shirts = {'me': Shirt.initial}
      ..ready = [ReadyShirt.og, ReadyShirt.tiger];
    looks = FakeLevelLooksRepository();
    hats = FakeHatsRepository();
  });

  Future<void> open(
    WidgetTester tester, {
    String location = '/changing-room',
    Size size = const Size(400, 1400),
    AppLook look = AppLook.stickers,
    double textScale = 1,
    bool hasLevels = true,
    bool hasShop = false,
  }) async {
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
            DisplaySettings(look: look),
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
              'own_shirt_enabled': 1,
              if (hasShop) 'shop_enabled': 1,
              'level_rewards_enabled': hasLevels ? 1 : 0,
            }),
          ),
          profileRepositoryProvider.overrideWithValue(profiles),
          shirtsRepositoryProvider.overrideWithValue(shirts),
          levelLooksRepositoryProvider.overrideWithValue(looks),
          hatsRepositoryProvider.overrideWithValue(hats),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    // Not about the home page.
    tester.takeException();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  bool isChosen(WidgetTester tester, String key) =>
      tester.widget<ShelfItem>(find.byKey(ValueKey(key))).isChosen;

  testWidgets('a hat is put on and taken off', (tester) async {
    hats
      ..owned = [Hat.cap, Hat.crown]
      ..worn = {'me': Hat.cap};
    await open(tester, hasShop: true);
    await tap(tester, 'tab_avatar');
    expect(isChosen(tester, 'hat_cap'), isTrue);
    await tap(tester, 'hat_crown');
    expect(hats.worn['me'], Hat.crown);
    expect(isChosen(tester, 'hat_crown'), isTrue);
    await tap(tester, 'hat_none');
    expect(hats.worn, isEmpty);
    expect(isChosen(tester, 'hat_none'), isTrue);
  });

  testWidgets('without a hat there is no place for them', (tester) async {
    await open(tester, hasShop: true);
    await tap(tester, 'tab_avatar');
    expect(find.text(loc.room_hats), findsNothing);
  });

  testWidgets('the sign and the picture on the profile lead there', (
    tester,
  ) async {
    await open(tester, location: '/profile');
    await tester.tap(find.text(loc.room_title));
    await tester.pumpAndSettle();
    expect(find.text(loc.room_mix), findsOneWidget);

    await open(tester, location: '/profile');
    await tester.tap(find.bySemanticsLabel(loc.room_open));
    await tester.pumpAndSettle();
    expect(find.text(loc.room_mix), findsOneWidget);
  });

  testWidgets('a shirt is put on by a tap, and none keeps the design', (
    tester,
  ) async {
    await open(tester);
    expect(isChosen(tester, 'shirt_own'), isTrue);
    await tap(tester, 'shirt_shirt_tiger');
    expect(shirts.wears, ['shirt_tiger']);
    expect(isChosen(tester, 'shirt_shirt_tiger'), isTrue);
    await tap(tester, 'shirt_none');
    expect(shirts.wears, ['shirt_tiger', null]);
    expect(shirts.shirts, {'me': Shirt.initial});
    await tap(tester, 'shirt_own');
    expect(shirts.worn, ownShirtCode);
    // Nothing else was saved.
    expect(profiles.avatars, isEmpty);
    expect(looks.saved, isEmpty);
  });

  testWidgets('an avatar, a frame, a colour and a title', (tester) async {
    await open(tester);
    await tap(tester, 'tab_avatar');
    await tap(tester, 'avatar_owl');
    expect(profiles.avatars, ['owl']);

    await tap(tester, 'tab_frame');
    await tap(tester, 'frame_substitute');
    expect(looks.saved.last.frame, FrameChoice.of(LevelFrameKind.substitute));
    // The highest one goes on with the level.
    await tap(tester, 'frame_starter');
    expect(looks.saved.last.frame, const FrameChoice.highest());
    await tap(tester, 'color_blue');
    expect(looks.saved.last.color, FrameColor.blue);

    await tap(tester, 'tab_title');
    await tap(tester, 'title_none');
    expect(looks.saved.last.title, const FrameChoice.none());
  });

  testWidgets('what a later level gives tells the level', (tester) async {
    await open(tester);
    await tap(tester, 'tab_frame');
    await tester.tap(find.text(loc.level_title_hall_of_fame));
    await tester.pumpAndSettle();
    expect(find.text(loc.room_locked(50)), findsOneWidget);
    expect(looks.saved, isEmpty);
  });

  testWidgets('a badge goes to the only place, and comes off', (tester) async {
    await open(tester);
    await tap(tester, 'tab_badge');
    expect(find.text(loc.room_badge_first), findsOneWidget);
    await tap(tester, 'badge_first_hit');
    expect(looks.saved.last.badges, [BadgeCode.firstHit]);
    await tap(tester, 'room_badge_0');
    expect(find.text(loc.room_badge_on_avatar), findsOneWidget);
    await tap(tester, 'badge_first_hit');
    expect(looks.saved.last.badges, isEmpty);
  });

  testWidgets('the dice changes everything, and it can be undone', (
    tester,
  ) async {
    await open(tester);
    expect(find.byKey(const ValueKey('room_undo')), findsNothing);
    await tap(tester, 'room_dice');
    expect(profiles.avatars.single, isNot('fox'));
    expect(shirts.wears.single, isNot(ownShirtCode));
    expect(looks.saved, hasLength(1));
    await tap(tester, 'room_undo');
    expect(profiles.avatars.last, 'fox');
    expect(shirts.wears.last, ownShirtCode);
    expect(find.byKey(const ValueKey('room_undo')), findsNothing);
  });

  testWidgets('of quick taps the latest is saved', (tester) async {
    await open(tester);
    await tap(tester, 'tab_avatar');
    final gate = profiles.avatarGate = Completer<void>();
    for (final key in ['owl', 'cat', 'bear']) {
      await tap(tester, 'avatar_$key');
      expect(isChosen(tester, 'avatar_$key'), isTrue);
    }
    profiles.avatarGate = null;
    gate.complete();
    await tester.pumpAndSettle();
    expect(profiles.avatars, ['owl', 'bear']);
    expect(isChosen(tester, 'avatar_bear'), isTrue);
  });

  testWidgets('what could not be saved comes off again', (tester) async {
    await open(tester);
    shirts.fails = true;
    await tap(tester, 'shirt_shirt_tiger');
    expect(find.text(loc.settings_save_error), findsOneWidget);
    expect(isChosen(tester, 'shirt_own'), isTrue);
    // And the next one is saved.
    shirts.fails = false;
    await tap(tester, 'shirt_shirt_og');
    expect(shirts.worn, 'shirt_og');
  });

  testWidgets('without the levels only the avatar and the shirt', (
    tester,
  ) async {
    await open(tester, hasLevels: false);
    expect(find.byKey(const ValueKey('tab_shirt')), findsOneWidget);
    expect(find.byKey(const ValueKey('tab_badge')), findsNothing);
    expect(find.byKey(const ValueKey('tab_frame')), findsNothing);
    await tap(tester, 'room_dice');
    expect(profiles.avatars, hasLength(1));
    expect(looks.saved, isEmpty);
  });

  for (final look in AppLook.values) {
    testWidgets('${look.name} fits on every screen', (tester) async {
      for (final (size, scale) in [
        (const Size(360, 640), 1.0),
        (const Size(390, 844), 2.0),
        (const Size(1280, 800), 1.0),
      ]) {
        await open(tester, size: size, look: look, textScale: scale);
        for (final tab in ['avatar', 'shirt', 'badge', 'frame', 'title']) {
          await tap(tester, 'tab_$tab');
          expect(tester.takeException(), isNull, reason: '$tab $size');
        }
      }
    });
  }

  group('the badges', () {
    final (a, b, c) = (BadgeCode.firstHit, BadgeCode.hits25, BadgeCode.hits100);
    test('take a place, change places and come off', () {
      expect(pinBadge([], a, 0), [a]);
      // An empty place means the first empty one.
      expect(pinBadge([a], b, 2), [a, b]);
      expect(pinBadge([a, b], c, 0), [c, b]);
      expect(pinBadge([a, b], b, 0), [b, a]);
      expect(pinBadge([a, b], a, 2), [b, a]);
      expect(pinBadge([a, b], a, 0), [b]);
    });
  });

  test('the dice only takes what the user has', () async {
    final wardrobe = Wardrobe(
      profile: testProfile(avatarKey: 'fox').profile,
      rewards: testRewards(),
      shirts: await shirts.fetchMine(),
      gifts: [Gift.polar],
    );
    final avatars = <String?>{};
    for (var seed = 0; seed < 200; seed++) {
      final outfit = wardrobe.shuffle(wardrobe.worn, Random(seed));
      avatars.add(outfit.avatarKey);
      expect(outfit.avatarKey, isNot('fox'));
      expect(wardrobe.shirtCodes, contains(outfit.shirt));
      expect(outfit.look!.badges, hasLength(1));
      expect([null, FrameColor.blue], contains(outfit.look!.color));
      expect(
        wardrobe.frames,
        contains(wardrobe.rewards!.wear(outfit.look!).frame),
      );
    }
    expect(avatars, {'bear', 'owl', 'frog', 'bunny', 'cat', 'gift_polar'});
  });
}
