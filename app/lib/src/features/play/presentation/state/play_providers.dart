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

/// Whether that place is the centre of the games, and the home screen only has
/// the ones with something to do.
final playHubEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(playTabEnabledProvider) &&
      ref.watch(
        appSettingsProvider.select(
          (settings) => settings.valueOrNull?['play_hub_enabled'] == 1,
        ),
      ),
);
