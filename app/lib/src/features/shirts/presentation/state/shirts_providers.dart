import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/batch_loader.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/shirts_repository.dart';
import '../../domain/shirt.dart';

/// Null when Supabase is not configured or nobody is signed in.
final shirtsRepositoryProvider = Provider<ShirtsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseShirtsRepository(client);
});

/// Null also while the server has the feature switched off.
final _activeRepositoryProvider = Provider<ShirtsRepository?>((ref) {
  final repository = ref.watch(shirtsRepositoryProvider);
  if (repository == null) return null;
  final isOn = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['own_shirt_enabled'] == 1,
    ),
  );
  return isOn ? repository : null;
});

/// Asks for the shirts of a screen in one call. Invalidate it to load every shirt
/// again.
final shirtLoaderProvider = Provider<BatchLoader<Shirt>?>((ref) {
  final repository = ref.watch(_activeRepositoryProvider);
  return repository == null
      ? null
      : BatchLoader(repository.fetchShirts, maxIds: ShirtsRepository.maxUsers);
});

/// The shirt of a user, or null. Kept, because the same players come again on
/// every screen.
final shirtProvider = FutureProvider.family<Shirt?, String>(
  (ref, userId) async =>
      userId.isEmpty ? null : ref.watch(shirtLoaderProvider)?.load(userId),
);

/// Null while the feature is off.
final myShirtProvider = FutureProvider.autoDispose<MyShirt?>((ref) async {
  ref.keepBetweenPages();
  return ref.watch(_activeRepositoryProvider)?.fetchMine();
});
