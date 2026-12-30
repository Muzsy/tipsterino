import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/batch_loader.dart';
import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/hats_repository.dart';
import '../../domain/hat.dart';

/// Null when Supabase is not configured or nobody is signed in.
final hatsRepositoryProvider = Provider<HatsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseHatsRepository(client);
});

/// Null also while the shop is switched off.
final _activeRepositoryProvider = Provider<HatsRepository?>((ref) {
  final repository = ref.watch(hatsRepositoryProvider);
  if (repository == null) return null;
  final isOn = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['shop_enabled'] == 1,
    ),
  );
  return isOn ? repository : null;
});

/// Asks for the hats of a screen in one call. Invalidate it to load every hat again.
final hatLoaderProvider = Provider<BatchLoader<Hat>?>((ref) {
  final repository = ref.watch(_activeRepositoryProvider);
  return repository == null
      ? null
      : BatchLoader(repository.fetchHats, maxIds: HatsRepository.maxUsers);
});

/// The hat of a user, or null. Kept, because the same players come again on every
/// screen.
final hatProvider = FutureProvider.family<Hat?, String>(
  (ref, userId) async =>
      userId.isEmpty ? null : ref.watch(hatLoaderProvider)?.load(userId),
);

/// Null while the shop is off.
final myHatsProvider = FutureProvider.autoDispose<MyHats?>((ref) async {
  ref.keepBetweenPages();
  return ref.watch(_activeRepositoryProvider)?.fetchMine();
});
