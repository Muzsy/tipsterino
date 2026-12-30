import 'package:flutter/material.dart';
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
import 'package:tipsterino/src/features/machine/data/machine_repository.dart';
import 'package:tipsterino/src/features/machine/domain/machine_round.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/machine/presentation/widgets/machine_scene.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/features/surprises/data/surprises_repository.dart';
import 'package:tipsterino/src/features/surprises/surprises.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_shop_repository.dart';

class _FakeSurprises implements SurprisesRepository {
  final found = <Surprise, int>{};
  bool fails = false;
  final notes = <String, String>{};

  @override
  Future<int> find(Surprise surprise) async {
    if (fails) throw Exception('offline');
    return found.update(surprise, (times) => times + 1, ifAbsent: () => 1);
  }

  @override
  Future<String?> dayNote(DateTime day, String locale) async {
    if (fails) throw Exception('offline');
    return notes['${day.month}-${day.day} $locale'];
  }
}

class _FakeMachine implements MachineRepository {
  @override
  Future<MachineRound?> fetch() async => MachineRound.fromMap({
    'round_id': 'r1',
    'closes_at': '2027-11-26T16:55:00+00:00',
    'closed_at': null,
    'win_xp': 30,
    'my_points': 0,
    'machine_points': 0,
    'has_tipped': false,
    'result': null,
    'record': {'won': 0, 'draw': 0, 'lost': 0},
    'matches': <Map<String, dynamic>>[],
  });

  @override
  Future<List<MachineRound>> fetchGames() async => [];

  @override
  Future<MachineGameAnswer> startGame({
    required String requestId,
    required ChallengeTips tips,
  }) => throw UnimplementedError();

  @override
  Future<bool> submitTips(String roundId, ChallengeTips tips) =>
      throw UnimplementedError();
}

void main() {
  final loc = AppLocalizationsHu();
  late _FakeSurprises surprises;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surprises = _FakeSurprises();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool isEnabled = true,
    AppLook look = AppLook.stickers,
    double width = 390,
    DateTime? now,
  }) async {
    tester.view
      ..physicalSize = Size(width, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await loadAppFonts(tester);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          initialDisplaySettingsProvider.overrideWithValue(
            DisplaySettings(locale: const Locale('hu'), look: look),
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
              'home_highlights_enabled': 1,
              'machine_enabled': 1,
              'shop_enabled': 1,
              'surprises_enabled': isEnabled ? 1 : 0,
            }),
          ),
          clockProvider.overrideWith(
            (_) => Stream.value(now ?? DateTime(2027, 11, 25, 12)),
          ),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile(avatarKey: 'fox')),
          ),
          machineRepositoryProvider.overrideWithValue(_FakeMachine()),
          shopRepositoryProvider.overrideWithValue(FakeShopRepository()),
          surprisesRepositoryProvider.overrideWithValue(surprises),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> poke(WidgetTester tester, Finder finder, [int times = 5]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(finder);
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  final duck = find.byType(DuckIcon).first;
  final robot = find.byType(MachineScene);
  final words = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is BannerWordsPainter,
  );

  Future<void> loadDrawings(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('the line of the day is on the home page', (tester) async {
    surprises.notes['11-25 hu'] = 'Szia, kedves nap!';
    await open(tester, '/home');
    expect(find.text('Szia, kedves nap!'), findsOneWidget);
    await open(tester, '/home', now: DateTime(2027, 11, 26, 12));
    expect(find.text('Szia, kedves nap!'), findsNothing);
    await open(tester, '/home', isEnabled: false);
    expect(find.text('Szia, kedves nap!'), findsNothing);
    surprises.fails = true;
    await open(tester, '/home');
    expect(find.byType(DayNote), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ducklings come only once', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, '/shop');
    final names = find.bySemanticsLabel(loc.hiddenNames.join(', '));
    await poke(tester, duck, 4);
    expect(surprises.found, isEmpty);
    await poke(tester, duck, 1);
    await loadDrawings(tester);
    expect(names, findsOneWidget);
    // The rest of the page does not slow them down.
    bool isStill() => tester
        .widgetList<SnapshotWidget>(find.byType(SnapshotWidget))
        .every((widget) => widget.controller.allowSnapshotting);
    expect(isStill(), isTrue);
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(find.byType(DucklingParade), findsNothing);
    expect(isStill(), isFalse);

    await poke(tester, duck);
    await loadDrawings(tester);
    expect(find.byType(DucklingParade), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    semantics.dispose();
  });

  testWidgets('pokes long after each other do not count', (tester) async {
    await open(tester, '/shop');
    await poke(tester, duck, 4);
    await tester.pump(const Duration(seconds: 4));
    await poke(tester, duck, 1);
    expect(surprises.found, isEmpty);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('the ducklings are not used up without the server', (
    tester,
  ) async {
    surprises.fails = true;
    await open(tester, '/shop');
    await poke(tester, duck);
    expect(find.byType(DucklingParade), findsNothing);
    surprises.fails = false;
    await poke(tester, duck);
    expect(find.byType(DucklingParade), findsOneWidget);
    await loadDrawings(tester);
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
  });

  testWidgets('the robot has one secret, then excuses, then kind words', (
    tester,
  ) async {
    await open(tester, '/machine');
    String line() => tester.widget<MachineScene>(robot).line;
    final usual = line();
    await poke(tester, robot, 1);
    expect(line(), loc.robotPoked.first);
    await poke(tester, robot, 4);
    expect(line(), loc.robotSecret);
    // It does not listen while it plays.
    await poke(tester, robot, 2);
    expect(line(), loc.robotSecret);
    await tester.pump(const Duration(seconds: 8));
    expect(line(), usual);

    final answers = <String>[];
    for (var i = 2; i <= 40; i++) {
      await poke(tester, robot);
      answers.add(line());
      await tester.pump(const Duration(seconds: 8));
    }
    expect(answers.first, loc.robotAgain.first);
    expect(loc.robotAgain.toSet(), containsAll(answers.take(3).toSet()));
    expect(answers, isNot(contains(loc.robotSecret)));
    expect(answers.toSet().intersection(loc.robotKind.toSet()), isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switched off there is nothing', (tester) async {
    await open(tester, '/shop', isEnabled: false);
    await poke(tester, duck);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/home');
    await tester.pumpAndSettle();
    expect(words, findsNothing);
    expect(surprises.found, isEmpty);
  });

  for (final look in AppLook.values) {
    testWidgets('${look.name} has a place for the words of the day', (
      tester,
    ) async {
      for (final width in [360.0, 1240.0]) {
        await open(tester, '/home', look: look, width: width);
        expect(words, findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
