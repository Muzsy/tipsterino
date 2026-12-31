import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/card_battle_repository.dart';
import '../../domain/card_battle.dart';

const cardBattleSetting = 'card_battle_enabled';

/// Null when Supabase is not configured or nobody is signed in.
final cardBattleRepositoryProvider = Provider<CardBattleRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseCardBattleRepository(client);
});

final cardBattleEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?[cardBattleSetting] == 1,
    ),
  ),
);

/// The open games and the fresh results. Empty while switched off.
final cardBattlesProvider = FutureProvider.autoDispose<List<CardBattle>>((
  ref,
) async {
  ref.keepBetweenPages();
  final repository = ref.watch(cardBattleRepositoryProvider);
  if (repository == null) return const [];
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?[cardBattleSetting] == 1 ? repository.fetchAll() : const [];
});

/// Loaded again while somebody looks at it, because friends come and go.
final cardBattleOptionsProvider = FutureProvider.autoDispose<CardBattleOptions>(
  (ref) async {
    final repository = ref.watch(cardBattleRepositoryProvider);
    final timer = Timer(const Duration(seconds: 20), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
    return repository == null
        ? const CardBattleOptions(machineLeft: 0, friends: [], leagues: [])
        : repository.fetchOptions();
  },
);
