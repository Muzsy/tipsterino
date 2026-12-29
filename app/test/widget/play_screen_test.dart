import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/events/application/user_events_provider.dart';

import '../support/test_event.dart';

void main() {
  final loc = AppLocalizationsEn();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(
    WidgetTester tester, {
    Map<String, int> settings = const {'play_tab_enabled': 1},
    AuthStatus status = AuthStatus.authenticated,
  }) async {
    tester.view.physicalSize = const Size(1800, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          currentUserIdProvider.overrideWithValue(
            status == AuthStatus.authenticated ? 'me' : null,
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith((_) async => AppSettings(settings)),
          unreadEventsProvider.overrideWith(
            (_) => Stream.value([testEvent('1', type: 'team', code: 'won')]),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  bool hasDot(WidgetTester tester, String tab) => tester
      .widget<Badge>(
        find.descendant(
          of: find.widgetWithText(NavigationDestination, tab),
          matching: find.byType(Badge),
        ),
      )
      .isLabelVisible;

  testWidgets('the games are on the tab, and no longer on the profile', (
    tester,
  ) async {
    await pump(
      tester,
      settings: {
        'play_tab_enabled': 1,
        'machine_enabled': 1,
        'teams_enabled': 1,
      },
    );
    expect(find.text(loc.leaderboardTab), findsNothing);
    expect(hasDot(tester, loc.playTab), isTrue);
    expect(hasDot(tester, loc.profileTab), isFalse);

    await tap(tester, loc.profileTab);
    expect(find.text(loc.challenges_title), findsNothing);
    expect(find.text(loc.teams_title), findsNothing);

    await tap(tester, loc.playTab);
    for (final game in [
      loc.challenges_title,
      loc.machine_title,
      loc.teams_title,
      loc.leaderboardTab,
    ]) {
      expect(find.widgetWithText(ListTile, game), findsOneWidget);
    }
    await tap(tester, loc.leaderboardTab);
    expect(find.widgetWithText(AppBar, loc.leaderboardTab), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
  });

  testWidgets('a game that is switched off is not listed', (tester) async {
    await pump(tester);
    await tap(tester, loc.playTab);
    expect(find.text(loc.challenges_title), findsOneWidget);
    expect(find.text(loc.machine_title), findsNothing);
    expect(find.text(loc.teams_title), findsNothing);
  });

  testWidgets('switched off, the menu is as before', (tester) async {
    await pump(tester, settings: {});
    expect(find.text(loc.playTab), findsNothing);
    expect(find.text(loc.leaderboardTab), findsOneWidget);
    expect(hasDot(tester, loc.profileTab), isTrue);
    await tap(tester, loc.profileTab);
    expect(find.text(loc.challenges_title), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in', (tester) async {
    await pump(tester, status: AuthStatus.unauthenticated);
    await tap(tester, loc.playTab);
    expect(find.text(loc.play_guest_notice), findsOneWidget);
    expect(find.text(loc.logInButton), findsOneWidget);
  });
}
