import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/app/router/app_router.dart';
import 'package:tipsterino/src/core/browser/push_browser.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/notifications/data/push_repository.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/settings/presentation/widgets/install_tile.dart';

import '../support/fake_profile_repository.dart';

class _FakeBrowser implements PushBrowser {
  @override
  bool isSupported = true;
  @override
  bool isBlocked = false;

  /// What the user answers when asked.
  bool willAllow = true;
  var questions = 0;
  BrowserSubscription? subscription;
  final opened = StreamController<String>.broadcast();

  @override
  Future<bool> requestPermission() async {
    questions++;
    isBlocked = !willAllow;
    return willAllow;
  }

  @override
  Future<BrowserSubscription?> currentSubscription() async => subscription;

  @override
  Future<BrowserSubscription> subscribe(String publicKey) async =>
      subscription = testSubscription(publicKey);

  @override
  Future<void> unsubscribe() async => subscription = null;

  @override
  Stream<String> get openedPaths => opened.stream;
}

class _FakePushes implements PushRepository {
  /// Language by address.
  final saved = <String, String>{};
  var isFailing = false;
  var isOfAnotherUser = false;

  @override
  Future<String?> fetchPublicKey() async => 'key';

  @override
  Future<void> save(
    BrowserSubscription subscription, {
    required String locale,
  }) async {
    if (isFailing) throw Exception('no connection');
    saved[subscription.endpoint] = locale;
  }

  @override
  Future<bool> confirm(
    BrowserSubscription subscription, {
    required String locale,
  }) async {
    if (isOfAnotherUser) return false;
    saved[subscription.endpoint] = locale;
    return true;
  }

  @override
  Future<void> delete(String endpoint) async => saved.remove(endpoint);

  PushPreferences preferences = (tickets: false, reminders: false);

  @override
  Future<PushPreferences?> fetchPreferences() async => preferences;

  @override
  Future<void> setPreferences({bool? tickets, bool? reminders}) async =>
      preferences = (
        tickets: tickets ?? preferences.tickets,
        reminders: reminders ?? preferences.reminders,
      );
}

BrowserSubscription testSubscription(String publicKey) => BrowserSubscription(
  endpoint: 'address',
  p256dh: 'p',
  auth: 'a',
  publicKey: publicKey,
);

void main() {
  final loc = AppLocalizationsEn();
  final tile = find.widgetWithText(SwitchListTile, loc.settings_push);
  late _FakeBrowser browser;
  late _FakePushes pushes;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    browser = _FakeBrowser();
    pushes = _FakePushes();
  });

  Future<void> openSettings(
    WidgetTester tester, {
    int isEnabled = 1,
    int isGameEnabled = 1,
    bool inMobileBrowser = false,
  }) async {
    await tester.pumpWidget(
      // Ends with the widgets, and so do its timers.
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
          currentUserIdProvider.overrideWith(
            (ref) =>
                ref.watch(authNotifierProvider).status ==
                    AuthStatus.authenticated
                ? 'me'
                : null,
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'push_enabled': isEnabled,
              'game_push_enabled': isGameEnabled,
            }),
          ),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile()),
          ),
          isInMobileBrowserProvider.overrideWithValue(inMobileBrowser),
          pushBrowserProvider.overrideWithValue(browser),
          pushRepositoryProvider.overrideWithValue(pushes),
        ],
        child: const TipsterinoApp(),
      ),
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    );
    await tester.pumpAndSettle();
    container.read(goRouterProvider).go('/settings');
    await tester.pumpAndSettle();
  }

  bool isOn(WidgetTester tester) => tester.widget<SwitchListTile>(tile).value;

  testWidgets('asks only when switched on, and can be switched off', (
    tester,
  ) async {
    await openSettings(tester);
    expect(isOn(tester), isFalse);
    expect(browser.questions, 0);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(browser.questions, 1);
    expect(isOn(tester), isTrue);
    expect(pushes.saved, {'address': 'en'});

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(browser.subscription, isNull);
    expect(pushes.saved, isEmpty);
  });

  testWidgets('a refusal is explained and not asked again', (tester) async {
    browser.willAllow = false;
    await openSettings(tester);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_push_blocked), findsOneWidget);
    expect(tester.widget<SwitchListTile>(tile).onChanged, isNull);
  });

  testWidgets('stays off when the server cannot save it', (tester) async {
    pushes.isFailing = true;
    await openSettings(tester);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_save_error), findsOneWidget);
    expect(isOn(tester), isFalse);
    expect(browser.subscription, isNull);
  });

  testWidgets('forgets the browser when signing out', (tester) async {
    browser.subscription = testSubscription('key');
    pushes.saved['address'] = 'hu';
    await openSettings(tester);
    expect(isOn(tester), isTrue);

    await tester.scrollUntilVisible(find.text(loc.logoutLabel), 100);
    await tester.tap(find.text(loc.logoutLabel));
    await tester.pumpAndSettle();
    expect(pushes.saved, isEmpty);
    expect(browser.subscription, isNull);
  });

  testWidgets('a session that ended elsewhere ends it too', (tester) async {
    browser.subscription = testSubscription('key');
    pushes.saved['address'] = 'en';
    await openSettings(tester);
    await container.read(authNotifierProvider.notifier).signOutLocally();
    await tester.pumpAndSettle();
    expect(browser.subscription, isNull);
  });

  testWidgets('drops what belongs to another user or an old key', (
    tester,
  ) async {
    browser.subscription = testSubscription('key');
    pushes.isOfAnotherUser = true;
    await openSettings(tester);
    expect(isOn(tester), isFalse);
    expect(browser.subscription, isNull);

    pushes.isOfAnotherUser = false;
    browser.subscription = testSubscription('old key');
    container.invalidate(pushProvider);
    await tester.pumpAndSettle();
    expect(isOn(tester), isFalse);
    expect(browser.subscription, isNull);
    expect(pushes.saved, isEmpty);
  });

  testWidgets('tells the server that it is there, whenever it is opened', (
    tester,
  ) async {
    // The server has forgotten this browser.
    browser.subscription = testSubscription('key');
    await openSettings(tester);
    expect(isOn(tester), isTrue);
    expect(pushes.saved, {'address': 'en'});
    expect(browser.questions, 0);

    pushes.saved.clear();
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(pushes.saved, {'address': 'en'});
  });

  testWidgets('is hidden while switched off on the server', (tester) async {
    await openSettings(tester, isEnabled: 0, inMobileBrowser: true);
    expect(find.text(loc.settings_push), findsNothing);
  });

  testWidgets(
    'tells how to get it on an iPhone',
    (tester) async {
      browser.isSupported = false;
      await openSettings(tester, inMobileBrowser: true);
      expect(tile, findsNothing);
      await tester.tap(find.text(loc.settings_push));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('a tapped notification opens its screen', (tester) async {
    await openSettings(tester);
    browser.opened.add('/settings/blocked-users');
    await tester.pumpAndSettle();
    expect(
      container.read(goRouterProvider).state.uri.path,
      '/settings/blocked-users',
    );
  });

  testWidgets('asks for each kind about the own game, once it is on', (
    tester,
  ) async {
    final reminders = find.widgetWithText(
      SwitchListTile,
      loc.settings_push_reminders,
    );
    await openSettings(tester);
    expect(reminders, findsNothing);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(reminders).value, isFalse);
    await tester.tap(reminders);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(reminders).value, isTrue);
    expect(pushes.preferences, (tickets: false, reminders: true));
  });

  testWidgets('nothing about the own game while that is off', (tester) async {
    await openSettings(tester, isGameEnabled: 0);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_push_tickets), findsNothing);
  });
}
