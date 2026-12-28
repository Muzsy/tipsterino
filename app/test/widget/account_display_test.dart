import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/settings/presentation/state/account_display_provider.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/fake_account_display_repository.dart';

void main() {
  /// Starts the app on the device whose storage is set, null for a guest.
  Future<ProviderContainer> start(
    WidgetTester tester,
    String? userId,
    FakeAccountDisplayRepository? account,
  ) async {
    final container = ProviderContainer(
      overrides: [
        initialDisplaySettingsProvider.overrideWithValue(
          await DisplaySettings.load(),
        ),
        currentUserIdProvider.overrideWithValue(userId),
        accountDisplayRepositoryProvider.overrideWithValue(account),
      ],
    );
    addTearDown(container.dispose);
    container.listen(accountDisplayProvider, (_, _) {});
    await tester.pump();
    return container;
  }

  void newDevice([Map<String, Object> stored = const {}]) =>
      SharedPreferences.setMockInitialValues(stored);

  DisplaySettings shown(ProviderContainer device) =>
      device.read(displaySettingsProvider);

  testWidgets('another device takes over the look and the language, but not '
      'the dark mode', (tester) async {
    final account = FakeAccountDisplayRepository();
    newDevice();
    final phone = await start(tester, 'a', account);
    final settings = phone.read(displaySettingsProvider.notifier);
    await settings.setLook(AppLook.stands);
    await settings.setLocale(const Locale('en'));
    await settings.setThemeMode(ThemeMode.dark);
    await tester.pump();

    newDevice({'display_look': 'comic', 'display_locale': 'hu'});
    final computer = await start(tester, 'a', account);
    expect(shown(computer).look, AppLook.stands);
    expect(shown(computer).locale, const Locale('en'));
    expect(shown(computer).themeMode, ThemeMode.system);
    expect((await DisplaySettings.load()).look, AppLook.stands);

    // Following the language of the device is a choice too.
    await computer.read(displaySettingsProvider.notifier).setLocale(null);
    await tester.pump();
    expect(account.locale, 'system');
    newDevice({'display_locale': 'hu'});
    expect(shown(await start(tester, 'a', account)).locale, isNull);
  });

  testWidgets('an open device follows when it is shown again', (tester) async {
    final account = FakeAccountDisplayRepository(look: 'stands');
    newDevice();
    final device = await start(tester, 'a', account);
    account.look = 'stickers';
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(shown(device).look, AppLook.stickers);
  });

  testWidgets('what was chosen before goes to an empty account, the default '
      'does not', (tester) async {
    final account = FakeAccountDisplayRepository();
    newDevice({'display_look': 'stickers', 'display_theme': 'dark'});
    await start(tester, 'a', account);
    expect(account.look, isNull);
    expect(account.locale, isNull);

    newDevice({'display_look': 'stands', 'display_locale': 'hu'});
    await start(tester, 'a', account);
    expect(account.look, 'stands');
    expect(account.locale, 'hu');
  });

  testWidgets('the next user of the device does not inherit it', (
    tester,
  ) async {
    newDevice();
    await start(
      tester,
      'a',
      FakeAccountDisplayRepository(look: 'stands', locale: 'en'),
    );
    final empty = FakeAccountDisplayRepository();
    final next = await start(tester, 'b', empty);
    expect(shown(next).look, AppLook.initial);
    expect(shown(next).locale, isNull);
    expect(empty.look, isNull);

    // What somebody chose as a guest is theirs.
    final guest = await start(tester, null, null);
    await guest.read(displaySettingsProvider.notifier).setLook(AppLook.stands);
    await tester.pump();
    final fresh = FakeAccountDisplayRepository();
    await start(tester, 'c', fresh);
    expect(fresh.look, 'stands');
  });

  testWidgets('a choice made offline is saved later', (tester) async {
    final account = FakeAccountDisplayRepository(look: 'stickers');
    newDevice();
    final offline = await start(tester, 'a', account);
    account.isOffline = true;
    await offline
        .read(displaySettingsProvider.notifier)
        .setLook(AppLook.stands);
    await tester.pump();
    expect(shown(offline).look, AppLook.stands);

    account.isOffline = false;
    final later = await start(tester, 'a', account);
    expect(shown(later).look, AppLook.stands);
    expect(account.look, 'stands');
  });

  testWidgets('a choice made while the account loads wins', (tester) async {
    final answer = Completer<void>();
    final account = FakeAccountDisplayRepository(look: 'stickers', locale: 'en')
      ..fetchDelay = answer.future;
    newDevice();
    final device = await start(tester, 'a', account);
    await device.read(displaySettingsProvider.notifier).setLook(AppLook.stands);
    await tester.pump();
    answer.complete();
    await tester.pump();
    expect(shown(device).look, AppLook.stands);
    expect(shown(device).locale, const Locale('en'));
    expect(account.look, 'stands');
  });

  testWidgets('a value of a newer app is skipped and kept', (tester) async {
    final account = FakeAccountDisplayRepository(
      look: 'hologram',
      locale: 'xx',
    );
    newDevice({'display_look': 'stands', 'display_locale': 'hu'});
    final device = await start(tester, 'a', account);
    expect(shown(device).look, AppLook.stands);
    expect(shown(device).locale, const Locale('hu'));
    expect(account.look, 'hologram');
    expect(account.locale, 'xx');
  });
}
