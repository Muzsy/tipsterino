import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/gifts_repository.dart';
import '../../domain/gift.dart';

/// Null when Supabase is not configured or nobody is signed in.
final giftsRepositoryProvider = Provider<GiftsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseGiftsRepository(client);
});

/// Null also while the server has the feature switched off.
final _activeRepositoryProvider = Provider<GiftsRepository?>((ref) {
  final repository = ref.watch(giftsRepositoryProvider);
  if (repository == null) return null;
  final isOn = ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['monthly_gifts_enabled'] == 1,
    ),
  );
  return isOn ? repository : null;
});

/// Null while the feature is off.
final myGiftsProvider = FutureProvider.autoDispose<MyGifts?>((ref) async {
  ref.keepBetweenPages();
  return ref.watch(_activeRepositoryProvider)?.fetchMine();
});

/// The months of a member. Null for others, and for who hides the badge.
final clubMonthsProvider = FutureProvider.autoDispose.family<int?, String>((
  ref,
  userId,
) async {
  if (userId == ref.watch(currentUserIdProvider)) ref.keepBetweenPages();
  return ref.watch(_activeRepositoryProvider)?.fetchClubMonths(userId);
});
