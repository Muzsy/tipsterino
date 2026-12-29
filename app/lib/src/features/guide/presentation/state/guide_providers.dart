import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/play/play.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/features/teams/teams.dart';

import '../../data/guide_repository.dart';
import '../../domain/guide_step.dart';

/// Null when Supabase is not configured or nobody is signed in.
final guideRepositoryProvider = Provider<GuideRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseGuideRepository(client);
});

/// Whether there is a guide. It shows the centre of the games, so it needs that
/// switched on too.
final guideEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(playHubEnabledProvider) &&
      ref.watch(
        appSettingsProvider.select(
          (settings) => settings.valueOrNull?['guide_enabled'] == 1,
        ),
      ),
);

/// Whether it should start by itself.
final guideDueProvider = FutureProvider.autoDispose<bool>((ref) async {
  final repository = ref.watch(guideRepositoryProvider);
  if (repository == null || !ref.watch(guideEnabledProvider)) return false;
  return repository.isDue();
});

/// The steps that are about something the user can see.
final guideStepsProvider = Provider.autoDispose<List<GuideStep>>((ref) {
  final hasTeams = ref.watch(teamsEnabledProvider);
  final hasShop = ref.watch(shopEnabledProvider);
  return [
    for (final step in GuideStep.values)
      if (switch (step) {
        GuideStep.team => hasTeams,
        GuideStep.shop => hasShop,
        _ => true,
      })
        step,
  ];
});

/// The step on screen, null while the guide is closed.
final guideProvider = NotifierProvider<GuideNotifier, GuideStep?>(
  GuideNotifier.new,
);

class GuideNotifier extends Notifier<GuideStep?> {
  /// Also when the server could not be told.
  bool _wasClosed = false;

  @override
  GuideStep? build() {
    ref.watch(currentUserIdProvider);
    _wasClosed = false;
    return null;
  }

  void start() => state = GuideStep.values.first;

  /// Starts for a new player, but only once.
  void startIfNew() {
    if (!_wasClosed && state == null) start();
  }

  void next() {
    final steps = ref.read(guideStepsProvider);
    final index = steps.indexOf(state!) + 1;
    if (index < steps.length) {
      state = steps[index];
    } else {
      close();
    }
  }

  Future<void> close() async {
    if (state == null) return;
    _wasClosed = true;
    state = null;
    try {
      await ref.read(guideRepositoryProvider)?.markSeen();
    } catch (error) {
      // It starts again at the next visit.
      debugPrint('Saving that the guide was seen failed: $error');
    }
  }
}
