import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/bets/presentation/screens/bets_screen.dart';
import 'package:tipsterino/src/features/home/presentation/screens/home_screen.dart';
import 'package:tipsterino/src/features/matches/presentation/screens/matches_screen.dart';
import 'package:tipsterino/src/features/profile/presentation/screens/profile_screen.dart';
import 'package:tipsterino/src/features/settings/presentation/screens/settings_screen.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';

void main() {
  late AppLocalizations loc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    loc = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Future<GoRouter> pumpApp(
    WidgetTester tester, {
    String path = '/home',
    double width = 400,
    AuthStatus status = AuthStatus.authenticated,
  }) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    if (path != '/home') {
      router.go(path);
      await tester.pumpAndSettle();
    }
    return router;
  }

  Future<void> swipe(
    WidgetTester tester,
    double dx, {
    double from = 200,
  }) async {
    await tester.dragFrom(Offset(from, 500), Offset(dx, 0));
    await tester.pumpAndSettle();
  }

  testWidgets('A finger pulls in the page beside', (tester) async {
    final router = await pumpApp(tester);

    final gesture = await tester.startGesture(const Offset(300, 500));
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(MatchesScreen), findsOneWidget);
    expect(tester.getTopLeft(find.byType(MatchesScreen)).dx, 300);
    expect(router.state.uri.path, '/home');

    // Not far enough.
    await gesture.up();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/home');
    expect(find.byType(MatchesScreen), findsNothing);

    await swipe(tester, -250);
    expect(router.state.uri.path, '/matches');
    expect(tester.getTopLeft(find.byType(MatchesScreen)).dx, 0);
    expect(find.byType(HomeScreen), findsNothing);

    await swipe(tester, 250);
    expect(router.state.uri.path, '/home');
  });

  testWidgets('A finger that stops has to pull in a third of a page', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    Future<String> pull(double part) async {
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final finger = await tester.startGesture(Offset(width - 40, 500));
      await finger.moveBy(const Offset(-40, 0));
      await finger.moveBy(Offset(-width * part, 0));
      await tester.pump(const Duration(seconds: 1));
      await finger.up(timeStamp: const Duration(seconds: 1));
      await tester.pumpAndSettle();
      return router.state.uri.path;
    }

    expect(await pull(0.2), '/home');
    expect(await pull(0.4), '/matches');
  });

  testWidgets('Nothing comes at the two ends', (tester) async {
    final router = await pumpApp(tester);
    await swipe(tester, 250, from: 100);
    expect(router.state.uri.path, '/home');
    router.go('/profile');
    await tester.pumpAndSettle();
    await swipe(tester, -250, from: 300);
    expect(router.state.uri.path, '/profile');
    expect(tester.getTopLeft(find.byType(ProfileScreen)).dx, 0);
  });

  testWidgets('The edges of the screen are for the browser', (tester) async {
    final router = await pumpApp(tester, path: '/matches');
    await swipe(tester, 300, from: 10);
    await swipe(tester, -300, from: 390);
    expect(router.state.uri.path, '/matches');
  });

  testWidgets('The tickets change their two lists first', (tester) async {
    final router = await pumpApp(tester, path: '/bets');
    int tab() =>
        DefaultTabController.of(tester.element(find.byType(TabBarView))).index;

    await swipe(tester, -250, from: 300);
    expect((router.state.uri.path, tab()), ('/bets', 1));
    await swipe(tester, 250, from: 100);
    expect((router.state.uri.path, tab()), ('/bets', 0));
    await swipe(tester, 250, from: 100);
    expect(router.state.uri.path, '/matches');

    router.go('/bets');
    await tester.pumpAndSettle();
    await swipe(tester, -250, from: 300);
    await swipe(tester, -250, from: 300);
    expect(router.state.uri.path, isNot('/bets'));
  });

  testWidgets('Other pages and wide windows are not swiped', (tester) async {
    final router = await pumpApp(tester, path: '/profile');
    await tester.tap(find.byTooltip(loc.settingsTab));
    await tester.pumpAndSettle();
    await swipe(tester, 250, from: 100);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(router.state.uri.path, '/settings');
  });

  testWidgets('A wide window is not swiped', (tester) async {
    final router = await pumpApp(tester, path: '/matches', width: 900);
    await swipe(tester, -400, from: 700);
    expect(router.state.uri.path, '/matches');
  });

  testWidgets('A guest is not led to the profile', (tester) async {
    final router = await pumpApp(
      tester,
      path: '/bets',
      status: AuthStatus.unauthenticated,
    );
    for (var i = 0; i < 3; i++) {
      await swipe(tester, -250, from: 300);
    }
    expect(router.state.uri.path, isNot(anyOf('/profile', '/auth/login')));
  });

  testWidgets('The other pages are built while the user does nothing', (
    tester,
  ) async {
    Finder page(Type type) => find.byType(type, skipOffstage: false);
    await pumpApp(tester);
    expect(page(BetsScreen), findsNothing);

    final finger = await tester.startGesture(const Offset(200, 500));
    await tester.pump(const Duration(seconds: 5));
    expect(page(MatchesScreen), findsNothing);
    await finger.up();

    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(page(MatchesScreen), findsOneWidget);
    expect(page(BetsScreen), findsOneWidget);
    expect(page(ProfileScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('The clock does not build the pages out of sight', (
    tester,
  ) async {
    var builds = 0;
    late DateTime now;
    final page = Consumer(
      builder: (_, ref, _) {
        now = ref.watchNow();
        builds++;
        return const SizedBox();
      },
    );
    var time = DateTime.utc(2030);
    final ticks = StreamController<DateTime>.broadcast();
    addTearDown(ticks.close);
    Future<void> tick() async {
      ticks.add(time = time.add(const Duration(seconds: 10)));
      await tester.pump();
      await tester.pump();
    }

    Future<void> show({required bool isCurrent}) => tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWith((_) => ticks.stream)],
        child: Consumer(
          builder: (_, ref, child) {
            // As the pages of the menu do together.
            ref.listen(clockProvider, (_, _) {});
            return child!;
          },
          child: MenuPage(isCurrent: isCurrent, swipe: null, child: page),
        ),
      ),
    );
    await show(isCurrent: true);
    await tick();
    expect(now, time);

    await show(isCurrent: false);
    final before = builds;
    await tick();
    await tick();
    expect(builds, before);

    await show(isCurrent: true);
    expect(now, time);
  });

  testWidgets('Coming back loads again, but not at once', (tester) async {
    var loads = 0;
    Widget page({required bool isCurrent}) => MenuPage(
      isCurrent: isCurrent,
      swipe: null,
      child: RefreshOnReturn(onReturn: () => loads++, child: const SizedBox()),
    );
    await tester.pumpWidget(page(isCurrent: true));
    await tester.pumpWidget(page(isCurrent: false));
    await tester.pumpWidget(page(isCurrent: true));
    expect(loads, 0);
    await tester.pumpWidget(page(isCurrent: false));
    await tester.pump(const Duration(seconds: 11));
    expect(loads, 0);
    await tester.pumpWidget(page(isCurrent: true));
    expect(loads, 1);
  });
}
