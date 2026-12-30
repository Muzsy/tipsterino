import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shirts/presentation/shirt_colors.dart';
import 'package:tipsterino/src/features/shirts/shirts.dart';

import '../support/fake_challenges_repository.dart';
import '../support/fake_cups_repository.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_shirts_repository.dart';

const _red = Shirt(
  pattern: ShirtPattern.stripes,
  main: ShirtColor.red,
  second: ShirtColor.white,
  sleeves: ShirtColor.red,
  number: 7,
);

void main() {
  final loc = AppLocalizationsEn();
  late FakeShirtsRepository shirts;
  late FakeChallengesRepository challenges;
  late FakeCupsRepository cups;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    shirts = FakeShirtsRepository();
    challenges = FakeChallengesRepository();
    cups = FakeCupsRepository();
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
            (_) async => AppSettings({
              'own_shirt_enabled': isEnabled ? 1 : 0,
              'cups_enabled': 1,
            }),
          ),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile()),
          ),
          shirtsRepositoryProvider.overrideWithValue(shirts),
          challengesRepositoryProvider.overrideWithValue(challenges),
          cupsRepositoryProvider.overrideWithValue(cups),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  List<Shirt> shown(WidgetTester tester) => [
    for (final picture in tester.widgetList<ShirtPicture>(
      find.byType(ShirtPicture),
    ))
      picture.shirt,
  ];

  testWidgets('nothing of it shows while it is switched off', (tester) async {
    shirts.shirts = {'me': _red};
    await open(tester, '/shirt', isEnabled: false);
    expect(find.text(loc.shirt_save), findsNothing);
    await open(tester, '/profile', isEnabled: false);
    expect(find.byType(ShirtPicture), findsNothing);
    await open(tester, '/changing-room', isEnabled: false);
    expect(find.text(loc.room_shirt), findsNothing);
    expect(shirts.requests, isEmpty);
  });

  testWidgets('a shirt is designed, then worn on the profile', (tester) async {
    await open(tester, '/profile');
    expect(find.byType(ShirtPicture), findsNothing);
    await tester.tap(find.text(loc.room_title));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.shirt_design));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(loc.shirt_pattern_name('hoops')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(loc.shirt_color('green')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.shirt_part('sleeves')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(loc.shirt_color('black')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(loc.shirt_number_more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.shirt_save));
    await tester.pumpAndSettle();

    const designed = Shirt(
      pattern: ShirtPattern.hoops,
      main: ShirtColor.green,
      second: ShirtColor.yellow,
      sleeves: ShirtColor.black,
      number: 11,
    );
    expect(shirts.shirts, {'me': designed});
    expect(find.text(loc.shirt_saved), findsOneWidget);
    // Back in the changing room, where it is on.
    expect(shown(tester).toSet(), {designed});
    expect(find.text(loc.shirt_change), findsOneWidget);
  });

  testWidgets('a plain shirt has no second colour to choose', (tester) async {
    await open(tester, '/shirt');
    final part = find.widgetWithText(ChoiceChip, loc.shirt_part('pattern'));
    await tester.tap(part);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(loc.shirt_pattern_name('plain')));
    await tester.pumpAndSettle();
    expect(part, findsNothing);
    await tester.tap(find.bySemanticsLabel(loc.shirt_color('pink')));
    await tester.pumpAndSettle();
    expect(shown(tester).first.main, ShirtColor.pink);
  });

  testWidgets('without the right to design it can only be deleted', (
    tester,
  ) async {
    shirts
      ..shirts = {'me': _red}
      ..canDesign = false;
    await open(tester, '/shirt');
    expect(find.text(loc.shirt_not_allowed), findsOneWidget);
    expect(find.text(loc.shirt_save), findsNothing);
    await tester.tap(find.text(loc.shirt_delete));
    await tester.pumpAndSettle();
    expect(shirts.shirts, isEmpty);
    expect(find.byType(ShirtPicture), findsNothing);
  });

  testWidgets('a ready shirt stays on when the own design is deleted', (
    tester,
  ) async {
    shirts
      ..shirts = {'me': _red}
      ..ready = [ReadyShirt.tiger]
      ..worn = ReadyShirt.tiger.code;
    await open(tester, '/shirt');
    await tester.tap(find.text(loc.shirt_delete));
    await tester.pumpAndSettle();
    expect(shirts.shirts, isEmpty);
    expect(shirts.worn, ReadyShirt.tiger.code);
  });

  testWidgets('a challenge has the shirts, and a big avatar against one', (
    tester,
  ) async {
    challenges.open = [testChallenge('c1', status: 'accepted')];
    shirts.shirts = {'zsofi': _red};
    await open(tester, '/challenges/c1');
    expect(shown(tester), [_red]);
    expect(tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).radius, 44);
  });

  testWidgets('a cup has them in the list and beside the trophy', (
    tester,
  ) async {
    cups.cups = [
      testCup(
        isFinished: true,
        players: [
          testCupPlayer('Zoe', points: 9, isWinner: true),
          testCupPlayer('Dan', points: 5, place: 2),
        ],
      ),
    ];
    shirts.shirts = {'id-Zoe': _red};
    await open(tester, '/cups/c1');
    expect(shown(tester), [_red, _red]);
    // Every player of the screen in one call.
    expect(shirts.requests.where((ids) => ids.contains('id-Zoe')), [
      unorderedEquals(['id-Zoe', 'id-Dan']),
    ]);
  });

  test('a shirt of a newer server is left out', () {
    Map<String, dynamic> map(String pattern) => {
      'pattern': pattern,
      'main': 'red',
      'second': 'white',
      'sleeves': 'red',
      'number': 7,
    };
    expect(Shirt.tryParse(map('stripes')), _red);
    expect(Shirt.tryParse(map('dots')), isNull);
    expect(Shirt.tryParse({'product': 'shirt_new', 'number': 7}), isNull);
    // From the shop, with the own number if there is one.
    final tiger = ReadyShirt.tiger.shirt;
    expect(Shirt.tryParse({'product': 'shirt_tiger', 'number': null}), tiger);
    expect(
      Shirt.tryParse({'product': 'shirt_tiger', 'number': 7}),
      tiger.copyWith(number: 7),
    );
  });

  testWidgets('every ready shirt has its pictures', (tester) async {
    // Made by scripts/ready_shirts.mjs.
    for (final ready in ReadyShirt.values) {
      final name = ready.shirt.pattern.name;
      for (final file in [name, '${name}_small']) {
        final data = await rootBundle.load('assets/shirts/$file.webp');
        expect(data.lengthInBytes, isPositive);
      }
    }
  });

  test('everything that a designed shirt is made of is there', () {
    for (final part in [
      'body',
      'sleeves',
      'shade',
      for (final pattern in ShirtPattern.designable)
        if (pattern != ShirtPattern.plain) pattern.name,
    ]) {
      for (final size in ['', '_small']) {
        final file = File('assets/shirts/parts/$part$size.webp');
        expect(file.existsSync(), isTrue, reason: file.path);
      }
    }
  });

  test('the number can be read on every pair of colours', () {
    for (final main in ShirtColor.values) {
      for (final second in ShirtColor.values) {
        final shirt = Shirt(
          pattern: ShirtPattern.halves,
          main: main,
          second: second,
          sleeves: main,
          number: 8,
        );
        final (:ink, :halo) = shirtInk(shirt);
        // Where the ink fades into the shirt, the halo around it stands out.
        for (final back in [main.value, second.value]) {
          expect(
            contrast(ink, back) >= 3 || contrast(halo, back) >= 3,
            isTrue,
            reason: '$main $second',
          );
        }
      }
    }
  });
}
