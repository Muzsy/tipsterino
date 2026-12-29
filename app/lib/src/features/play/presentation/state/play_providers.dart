import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/settings/app_settings.dart';

/// Whether the games with others have their own place in the menu.
final playTabEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['play_tab_enabled'] == 1,
    ),
  ),
);
