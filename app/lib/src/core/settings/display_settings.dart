import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/theme/app_look.dart';

/// Language, look and theme shown on this device. The language and the look also
/// belong to the account: `account_display_provider.dart` keeps them the same.
class DisplaySettings {
  const DisplaySettings({
    this.locale,
    this.look = AppLook.initial,
    this.themeMode = ThemeMode.system,
  });

  /// Null follows the phone.
  final Locale? locale;
  final AppLook look;
  final ThemeMode themeMode;

  static const _localeKey = 'display_locale';
  static const _lookKey = 'display_look';
  static const _themeKey = 'display_theme';

  static Future<DisplaySettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString(_localeKey);
    return DisplaySettings(
      locale: language == null ? null : Locale(language),
      look:
          AppLook.values.asNameMap()[prefs.getString(_lookKey)] ??
          AppLook.initial,
      themeMode:
          ThemeMode.values.asNameMap()[prefs.getString(_themeKey)] ??
          ThemeMode.system,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final language = locale?.languageCode;
    await (language == null
        ? prefs.remove(_localeKey)
        : prefs.setString(_localeKey, language));
    await prefs.setString(_lookKey, look.name);
    await prefs.setString(_themeKey, themeMode.name);
  }
}

/// What was saved, loaded before the app starts so that nothing flickers.
final initialDisplaySettingsProvider = Provider<DisplaySettings>(
  (_) => const DisplaySettings(),
);

class DisplaySettingsNotifier extends Notifier<DisplaySettings> {
  @override
  DisplaySettings build() => ref.watch(initialDisplaySettingsProvider);

  Future<void> setLocale(Locale? locale) => _set(
    DisplaySettings(
      locale: locale,
      look: state.look,
      themeMode: state.themeMode,
    ),
  );

  Future<void> setLook(AppLook look) => _set(
    DisplaySettings(
      locale: state.locale,
      look: look,
      themeMode: state.themeMode,
    ),
  );

  /// From the account of the user.
  Future<void> setLookAndLocale(AppLook look, Locale? locale) => _set(
    DisplaySettings(locale: locale, look: look, themeMode: state.themeMode),
  );

  Future<void> setThemeMode(ThemeMode themeMode) => _set(
    DisplaySettings(
      locale: state.locale,
      look: state.look,
      themeMode: themeMode,
    ),
  );

  Future<void> _set(DisplaySettings settings) async {
    state = settings;
    try {
      await settings.save();
    } catch (error) {
      debugPrint('Saving the display settings failed: $error');
    }
  }
}

final displaySettingsProvider =
    NotifierProvider<DisplaySettingsNotifier, DisplaySettings>(
      DisplaySettingsNotifier.new,
    );
