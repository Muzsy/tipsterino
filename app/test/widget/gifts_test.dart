import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/gifts/gifts.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_challenges_repository.dart';
import '../support/fake_gifts_repository.dart';
import '../support/fake_profile_repository.dart';

final _gifts = [
  MonthlyGift(
    gift: Gift.polar,
    month: DateTime(2027),
    isOwned: true,
    isNew: true,
  ),
  MonthlyGift(gift: Gift.slide, month: DateTime(2027, 2), isOwned: true),
  MonthlyGift(gift: Gift.panda, month: DateTime(2100, 3)),
];

void main() {
  final loc = AppLocalizationsEn();
  late FakeGiftsRepository gifts;
  late FakeProfileRepository profiles;
  late FakeChallengesRepository challenges;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    gifts = FakeGiftsRepository()..gifts = _gifts;
    profiles = FakeProfileRepository(testProfile(level: 3));
    challenges = FakeChallengesRepository();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
  }) async {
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
            (_) async =>
                AppSettings({'monthly_gifts_enabled': isEnabled ? 1 : 0}),
          ),
          profileRepositoryProvider.overrideWithValue(profiles),
          giftsRepositoryProvider.overrideWithValue(gifts),
          challengesRepositoryProvider.overrideWithValue(challenges),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Finder scene(Gift gift) => find.byWidgetPredicate(
    (widget) => widget is GiftScene && widget.gift == gift,
  );

  testWidgets('nothing of it shows while it is switched off', (tester) async {
    gifts.clubMonths = {'me': 3};
    await open(tester, '/gifts', isEnabled: false);
    expect(find.text(loc.gifts_intro), findsNothing);
    expect(find.byType(ClubBadge), findsNothing);
    expect(gifts.fetches, 0);
  });

  testWidgets('the new gift is on the home page until it is put away', (
    tester,
  ) async {
    await open(tester, '/home');
    await tester.tap(find.text(loc.gifts_arrived('January')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.gifts_later));
    await tester.pumpAndSettle();
    expect(gifts.uses, [(Gift.polar, false)]);
    expect(find.text(loc.gifts_arrived('January')), findsNothing);
  });

  testWidgets('an avatar is put on, and can be chosen later too', (
    tester,
  ) async {
    await open(tester, '/gifts');
    await tester.tap(find.text(loc.gift_name('polar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.gifts_use_avatar));
    await tester.pumpAndSettle();
    expect(gifts.uses, [(Gift.polar, true)]);
    expect(find.text(loc.gifts_used), findsOneWidget);

    await open(tester, '/profile');
    await tester.tap(find.text(loc.look_edit));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.look_avatar));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('avatar_gift_panda')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('avatar_gift_polar')));
    await tester.pumpAndSettle();
    expect(profiles.avatars, ['gift_polar']);
  });

  testWidgets('every gift has a small picture', (tester) async {
    // Made by scripts/gift_thumbnails.mjs.
    for (final gift in Gift.values) {
      final file = 'assets/gifts/small/${gift.name}.webp';
      expect((await rootBundle.load(file)).lengthInBytes, isPositive);
    }
  });

  testWidgets('a celebration is put on and taken off', (tester) async {
    await open(tester, '/gifts');
    await tester.tap(find.text(loc.gift_name('slide')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.gifts_use_celebration));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.gift_name('slide')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.gifts_stop_celebration));
    await tester.pumpAndSettle();
    expect(gifts.uses, [(Gift.slide, true), (Gift.slide, false)]);
  });

  testWidgets('a gift that is not here yet can only be looked at', (
    tester,
  ) async {
    await open(tester, '/gifts');
    await tester.tap(find.text(loc.gift_name('panda')));
    await tester.pumpAndSettle();
    expect(find.text(loc.gifts_coming('March')), findsOneWidget);
    expect(find.text(loc.gifts_use_avatar), findsNothing);
  });

  testWidgets('the badge of a member can be hidden', (tester) async {
    gifts.clubMonths = {'me': 14};
    await open(tester, '/profile');
    expect(find.byType(ClubBadge), findsOneWidget);
    await open(tester, '/gifts');
    expect(find.text(loc.gifts_club_grade('gold')), findsOneWidget);
    await tester.tap(find.text(loc.gifts_club_show));
    await tester.pumpAndSettle();
    expect(gifts.isBadgeHidden, isTrue);
    await open(tester, '/profile');
    expect(find.byType(ClubBadge), findsNothing);
  });

  testWidgets('the scene of the winner is above the result', (tester) async {
    challenges.open = [
      testChallenge('c1', status: 'finished', giftCelebration: 'gift_seal'),
    ];
    await open(tester, '/challenges/c1');
    expect(scene(Gift.seal), findsOneWidget);
  });

  test('the grade grows with the months', () {
    expect([1, 5, 6, 11, 12, 30].map(ClubGrade.of), const [
      ClubGrade.bronze,
      ClubGrade.bronze,
      ClubGrade.silver,
      ClubGrade.silver,
      ClubGrade.gold,
      ClubGrade.gold,
    ]);
  });

  testWidgets('no name of a gift breaks inside a word', (tester) async {
    await loadAppFonts(tester);
    gifts.gifts = [
      for (final gift in Gift.values)
        MonthlyGift(gift: gift, month: DateTime(2100, gift.index + 1)),
    ];
    await open(tester, '/gifts');
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    ).read(displaySettingsProvider.notifier);
    await settings.setLocale(const Locale('hu'));
    for (final look in AppLook.values) {
      await settings.setLook(look);
      for (final width in [320.0, 360.0, 390.0, 412.0, 430.0, 600.0]) {
        tester.view.physicalSize = Size(width * 3, 6000);
        await tester.pumpAndSettle();
        for (final gift in Gift.values) {
          final name = AppLocalizationsHu().gift_name(gift.name);
          final text = tester.renderObject<RenderParagraph>(find.text(name));
          expect(
            text.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(text.constraints.maxWidth),
            reason: '$name, ${look.name}, $width',
          );
        }
      }
    }
  });
}
