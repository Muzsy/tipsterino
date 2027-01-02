import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import 'package:tipsterino/src/features/card_battle/presentation/state/card_battle_providers.dart';
import 'package:tipsterino/src/features/more_less/presentation/state/more_less_providers.dart';

import '../../data/penalty_repository.dart';
import '../../domain/penalty_duel.dart';

const penaltySetting = 'penalty_duels_enabled';

/// Null when Supabase is not configured or nobody is signed in.
final penaltyRepositoryProvider = Provider<PenaltyRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabasePenaltyRepository(client);
});

final penaltyEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?[penaltySetting] == 1,
    ),
  ),
);

/// The open duels and the fresh results. Empty while switched off.
final penaltyDuelsProvider = FutureProvider.autoDispose<List<PenaltyDuel>>((
  ref,
) async {
  ref.keepBetweenPages();
  final repository = ref.watch(penaltyRepositoryProvider);
  if (repository == null) return const [];
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?[penaltySetting] == 1 ? repository.fetchAll() : const [];
});

/// Loaded again while somebody looks at it, because friends come and go.
final penaltyOpponentsProvider = FutureProvider.autoDispose<PenaltyOpponents>((
  ref,
) async {
  final repository = ref.watch(penaltyRepositoryProvider);
  final timer = Timer(const Duration(seconds: 20), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return repository == null
      ? const PenaltyOpponents(machineLeft: 0, friends: [])
      : repository.fetchOpponents();
});

/// Lets friends see that the user is here, as long as the app is on the screen.
final presenceProvider = Provider.autoDispose<void>((ref) {
  // The other quick games show who is here too.
  if (!ref.watch(penaltyEnabledProvider) &&
      !ref.watch(moreLessEnabledProvider) &&
      !ref.watch(cardBattleEnabledProvider) &&
      !ref.watch(footballQuizEnabledProvider)) {
    return;
  }
  final repository = ref.watch(penaltyRepositoryProvider);
  if (repository == null) return;
  Future<void> report() async {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      return;
    }
    try {
      await repository.reportPresence();
    } catch (error) {
      // The next one is half a minute away.
      debugPrint('Reporting the presence failed: $error');
    }
  }

  unawaited(report());
  final timer = Timer.periodic(const Duration(seconds: 30), (_) => report());
  ref.onDispose(timer.cancel);
});
