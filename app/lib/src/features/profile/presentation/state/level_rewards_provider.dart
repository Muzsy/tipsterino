import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/settings/app_settings.dart';

/// Whether the titles and frames are switched on.
final levelRewardsEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(appSettingsProvider).valueOrNull?['level_rewards_enabled'] == 1,
);
