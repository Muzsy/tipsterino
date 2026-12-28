import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/browser/push_browser.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/push_repository.dart';

final pushBrowserProvider = Provider<PushBrowser>((_) => createPushBrowser());

final pushRepositoryProvider = Provider<PushRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabasePushRepository(client);
});

/// Whether this browser gets notifications while the website is closed.
enum PushStatus {
  /// Not in this browser, signed out, or switched off on the server.
  unavailable,
  off,
  on,

  /// The user forbade it in the browser.
  blocked,
}

/// Kept alive by the notices, so that a browser never keeps getting the
/// notifications of somebody who is not signed in on it any more.
final pushProvider = AsyncNotifierProvider<PushNotifier, PushStatus>(
  PushNotifier.new,
);

class PushNotifier extends AsyncNotifier<PushStatus> {
  PushBrowser get _browser => ref.read(pushBrowserProvider);
  PushRepository get _repository => ref.read(pushRepositoryProvider)!;

  /// The language of the app: the server writes the texts.
  String _locale(Locale? chosen) => basicLocaleListResolution(
    chosen == null ? PlatformDispatcher.instance.locales : [chosen],
    AppLocalizations.supportedLocales,
  ).languageCode;

  @override
  Future<PushStatus> build() async {
    if (!_browser.isSupported || ref.watch(pushRepositoryProvider) == null) {
      return PushStatus.unavailable;
    }
    final userId = ref.watch(currentUserIdProvider);
    final auth = ref.watch(authNotifierProvider.select((it) => it.status));
    if (auth == AuthStatus.unauthenticated) await _browser.unsubscribe();
    if (userId == null) return PushStatus.unavailable;
    final locale = _locale(
      ref.watch(displaySettingsProvider.select((display) => display.locale)),
    );
    final isEnabled = await ref.watch(
      appSettingsProvider.selectAsync(
        (settings) => settings?['push_enabled'] == 1,
      ),
    );
    if (!isEnabled) return PushStatus.unavailable;

    final subscription = await _browser.currentSubscription();
    if (subscription == null) return _offOrBlocked();
    // The key first: a browser with an old one must not be saved again.
    if (subscription.publicKey == await _repository.fetchPublicKey() &&
        await _repository.confirm(subscription, locale: locale)) {
      return PushStatus.on;
    }
    // Of another user, or made for an earlier key of the server.
    await _browser.unsubscribe();
    return _offOrBlocked();
  }

  PushStatus _offOrBlocked() =>
      _browser.isBlocked ? PushStatus.blocked : PushStatus.off;

  /// Call it right from a tap, see [PushBrowser.requestPermission].
  Future<void> turnOn() async {
    if (!await _browser.requestPermission()) {
      state = AsyncData(_offOrBlocked());
      return;
    }
    final publicKey = await _repository.fetchPublicKey();
    if (publicKey == null) throw StateError('The server has no push key');
    final subscription = await _browser.subscribe(publicKey);
    try {
      await _repository.save(
        subscription,
        locale: _locale(ref.read(displaySettingsProvider).locale),
      );
    } catch (_) {
      await _browser.unsubscribe();
      rethrow;
    }
    state = const AsyncData(PushStatus.on);
  }

  Future<void> turnOff() async {
    final subscription = await _browser.currentSubscription();
    if (subscription != null) {
      // First in the browser: that is enough even if the server is not reached.
      await _browser.unsubscribe();
      await _repository.delete(subscription.endpoint);
    }
    state = AsyncData(_offOrBlocked());
  }

  /// Before signing out, which must not fail because of this.
  Future<void> forgetBrowser() async {
    if (state.valueOrNull != PushStatus.on) return;
    try {
      await turnOff().timeout(const Duration(seconds: 5));
    } catch (error) {
      debugPrint('Switching off the notifications failed: $error');
    }
  }
}

/// Null while the feature is off, or this browser gets no notifications.
final pushPreferencesProvider = FutureProvider.autoDispose<PushPreferences?>((
  ref,
) async {
  final isOn = ref.watch(
    pushProvider.select((status) => status.valueOrNull == PushStatus.on),
  );
  final settings = await ref.watch(appSettingsProvider.future);
  if (!isOn || settings?['game_push_enabled'] != 1) return null;
  return ref.watch(pushRepositoryProvider)?.fetchPreferences();
});
