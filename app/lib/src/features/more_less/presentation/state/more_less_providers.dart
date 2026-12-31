import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/more_less_repository.dart';
import '../../domain/more_less_game.dart';

const moreLessSetting = 'more_less_enabled';

/// Null when Supabase is not configured or nobody is signed in.
final moreLessRepositoryProvider = Provider<MoreLessRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseMoreLessRepository(client);
});

final moreLessEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?[moreLessSetting] == 1,
    ),
  ),
);

/// The open games and the fresh results. Empty while switched off.
final moreLessGamesProvider = FutureProvider.autoDispose<List<MoreLessGame>>((
  ref,
) async {
  ref.keepBetweenPages();
  final repository = ref.watch(moreLessRepositoryProvider);
  if (repository == null) return const [];
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?[moreLessSetting] == 1 ? repository.fetchAll() : const [];
});

/// Loaded again while somebody looks at it, because friends come and go.
final moreLessOptionsProvider = FutureProvider.autoDispose<MoreLessOptions>((
  ref,
) async {
  final repository = ref.watch(moreLessRepositoryProvider);
  final timer = Timer(const Duration(seconds: 20), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return repository == null
      ? const MoreLessOptions(machineLeft: 0, friends: [], leagues: [])
      : repository.fetchOptions();
});
