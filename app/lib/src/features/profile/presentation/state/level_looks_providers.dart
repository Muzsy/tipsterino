import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/batch_loader.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/level_looks_repository.dart';
import '../../domain/level_look.dart';

/// Null when Supabase is not configured or nobody is signed in.
final levelLooksRepositoryProvider = Provider<LevelLooksRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseLevelLooksRepository(client);
});

/// Null also while the server has the feature switched off.
final _activeRepositoryProvider = Provider<LevelLooksRepository?>((ref) {
  final repository = ref.watch(levelLooksRepositoryProvider);
  if (repository == null) return null;
  final isOn = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['level_rewards_enabled'] == 1,
    ),
  );
  return isOn ? repository : null;
});

/// Asks for the avatars of a screen in one call. Invalidate it to load every look
/// again.
final lookLoaderProvider = Provider<BatchLoader<LevelLook>?>((ref) {
  final repository = ref.watch(_activeRepositoryProvider);
  return repository == null
      ? null
      : BatchLoader(
          repository.fetchLooks,
          maxIds: LevelLooksRepository.maxUsers,
        );
});

/// What a user wears. Null when nothing, or when it cannot be seen. Kept, because
/// the same avatars come again on every screen.
final lookProvider = FutureProvider.family<LevelLook?, String>(
  (ref, userId) async => ref.watch(lookLoaderProvider)?.load(userId),
);

/// Null while the feature is off.
final levelRewardsProvider = FutureProvider.autoDispose<LevelRewards?>((
  ref,
) async {
  ref.keepBetweenPages();
  return ref.watch(_activeRepositoryProvider)?.fetchRewards();
});
