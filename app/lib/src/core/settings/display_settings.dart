import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Language and theme chosen on this device.
class DisplaySettings {
  const DisplaySettings({this.locale, this.themeMode = ThemeMode.system});

  /// Null follows the phone.
  final Locale? locale;
  final ThemeMode themeMode;

  static const _localeKey = 'display_locale';
  static const _themeKey = 'display_theme';

  static Future<DisplaySettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString(_localeKey);
    return DisplaySettings(
      locale: language == null ? null : Locale(language),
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

  Future<void> setLocale(Locale? locale) =>
      _set(DisplaySettings(locale: locale, themeMode: state.themeMode));

  Future<void> setThemeMode(ThemeMode themeMode) =>
      _set(DisplaySettings(locale: state.locale, themeMode: themeMode));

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
