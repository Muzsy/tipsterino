import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/app/router/app_router.dart';
import 'package:tipsterino/src/app/update/app_update_bar.dart';
import 'package:tipsterino/src/app/update/app_update_provider.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

void main() {
  final loc = AppLocalizationsHu();
  final bar = find.text(loc.update_available);
  late ProviderContainer container;
  late Future<String?> Function() served;
  late int checks;
  late int reloads;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    served = () async => 'old';
    checks = 0;
    reloads = 0;
  });

  Future<void> pump(WidgetTester tester, {String own = 'old'}) async {
    tester.view
      ..physicalSize = const Size(390, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [
        ownReleaseProvider.overrideWithValue(own),
        servedReleaseProvider.overrideWithValue(() {
          checks++;
          return served();
        }),
        reloadPageProvider.overrideWithValue(() => reloads++),
        initialDisplaySettingsProvider.overrideWithValue(
          const DisplaySettings(locale: Locale('hu')),
        ),
        authNotifierProvider.overrideWith(
          (ref) => AuthNotifier(
            ref,
            initialState: const AuthViewState(status: AuthStatus.authenticated),
            autoListen: false,
          ),
        ),
        supabaseConfigProvider.overrideWithValue(
          const SupabaseConfiguration(isConfigured: false),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The checking timer has to end within the test.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  }

  Future<void> comeBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('coming back to an old page offers the new release', (
    tester,
  ) async {
    await pump(tester);
    await comeBack(tester);
    expect(checks, 1);
    expect(bar, findsNothing);

    served = () async => 'new';
    await comeBack(tester);
    expect(bar, findsOneWidget);
    expect(reloads, 0);

    await tester.tap(find.text(loc.update_reload));
    expect(reloads, 1);
    await finish(tester);
  });

  testWidgets('a page left open checks by itself, but not in the background', (
    tester,
  ) async {
    await pump(tester);
    served = () async => 'new';
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(AppUpdateNotifier.checkInterval);
    expect(checks, 0);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(checks, 1);
    await tester.pump(AppUpdateNotifier.checkInterval);
    expect(checks, 2);
    expect(bar, findsOneWidget);
    await finish(tester);
  });

  testWidgets('a closed bar returns only for a later release', (tester) async {
    await pump(tester);
    served = () async => 'new';
    await comeBack(tester);
    await tester.tap(find.byTooltip(loc.notice_close));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    await comeBack(tester);
    expect(bar, findsNothing);

    served = () async => 'newer';
    await comeBack(tester);
    expect(bar, findsOneWidget);
    await finish(tester);
  });

  testWidgets('no answer changes nothing', (tester) async {
    await pump(tester);
    served = () async => null;
    await comeBack(tester);
    expect(bar, findsNothing);
    served = () => Future.error('offline');
    await comeBack(tester);
    expect(bar, findsNothing);
    await finish(tester);
  });

  testWidgets('a build without a release does not check', (tester) async {
    await pump(tester, own: '');
    await comeBack(tester);
    await tester.pump(AppUpdateNotifier.checkInterval);
    expect(checks, 0);
    await finish(tester);
  });

  testWidgets('stays away from forms and from a started slip', (tester) async {
    await pump(tester);
    served = () async => 'new';
    await comeBack(tester);
    final router = container.read(goRouterProvider);
    Future<void> open(String path) async {
      router.go(path);
      await tester.pumpAndSettle();
    }

    await open('/friends');
    expect(bar, findsNothing);
    await open('/matches/slip');
    expect(bar, findsNothing);
    await open('/matches');
    expect(bar, findsOneWidget);

    await container
        .read(betSlipProvider.notifier)
        .toggle(
          BetPick(
            fixtureId: 1,
            homeTeam: 'A',
            awayTeam: 'B',
            kickoffAt: DateTime.utc(2100),
            bettingClosesAt: DateTime.utc(2100),
            outcome: BetOutcome.home,
            odds: 2,
          ),
        );
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    await open('/bets');
    expect(bar, findsOneWidget);
    await finish(tester);
  });

  for (final look in AppLook.values) {
    testWidgets('fits a narrow phone in the look ${look.name}', (tester) async {
      await pump(tester);
      served = () async => 'new';
      await comeBack(tester);
      tester.view.physicalSize = const Size(320, 568);
      // Only the bar: the wide letters of the tests do not fit elsewhere.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.of(look, Brightness.light),
            locale: const Locale('hu'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              bottomNavigationBar: AppUpdateBar(location: '/home'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(bar, findsOneWidget);
      for (final button in [
        find.widgetWithText(TextButton, loc.update_reload),
        find.byType(IconButton),
      ]) {
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      await finish(tester);
    });
  }
}
