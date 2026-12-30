import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/machine_repository.dart';
import '../../domain/machine_round.dart';

/// Null when Supabase is not configured or nobody is signed in.
final machineRepositoryProvider = Provider<MachineRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseMachineRepository(client);
});

/// The latest round of the week. Null before the first one and while switched off.
final machineRoundProvider = FutureProvider.autoDispose<MachineRound?>((
  ref,
) async {
  ref.keepBetweenPages();
  final repository = ref.watch(machineRepositoryProvider);
  if (repository == null) return null;
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?['machine_enabled'] == 1 ? repository.fetch() : null;
});

/// Whether the user can start games on matches of their own choice.
final machineGamesEnabledProvider = Provider.autoDispose<bool>((ref) {
  final settings = ref.watch(appSettingsProvider).valueOrNull;
  return settings?['machine_enabled'] == 1 &&
      settings?['machine_games_enabled'] == 1;
});

/// The games on chosen matches, the running ones first. Empty while switched off.
final machineGamesProvider = FutureProvider.autoDispose<List<MachineRound>>((
  ref,
) async {
  ref.keepBetweenPages();
  final repository = ref.watch(machineRepositoryProvider);
  if (repository == null) return const [];
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?['machine_enabled'] == 1 &&
          settings?['machine_games_enabled'] == 1
      ? repository.fetchGames()
      : const [];
});

/// Whether the user can start one more game today. True while the games are not
/// known yet: the server checks it again.
final canStartMachineGameProvider = Provider.autoDispose<bool>((ref) {
  if (!ref.watch(machineGamesEnabledProvider)) return false;
  final limit = ref
      .watch(appSettingsProvider)
      .valueOrNull?['machine_games_per_day'];
  final games = ref.watch(machineGamesProvider).valueOrNull ?? const [];
  return limit == null ||
      games.where((game) => game.isStartedToday).length < limit;
});
