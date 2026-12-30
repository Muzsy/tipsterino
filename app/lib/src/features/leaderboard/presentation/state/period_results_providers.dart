import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/period_results_repository.dart';
import '../../domain/period_result.dart';

/// Null when Supabase is not configured or nobody is signed in.
final periodResultsRepositoryProvider = Provider<PeriodResultsRepository?>((
  ref,
) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabasePeriodResultsRepository(client);
});

/// Null also while the server has the feature switched off.
final _activeRepositoryProvider =
    Provider.autoDispose<PeriodResultsRepository?>((ref) {
      final repository = ref.watch(periodResultsRepositoryProvider);
      if (repository == null) return null;
      final isOn = ref.watch(
        appSettingsProvider.select(
          (settings) => settings.valueOrNull?['period_results_enabled'] == 1,
        ),
      );
      return isOn ? repository : null;
    });

final periodResultsProvider = FutureProvider.autoDispose<List<PeriodResult>>((
  ref,
) async {
  ref.keepBetweenPages();
  return await ref.watch(_activeRepositoryProvider)?.fetchResults() ?? const [];
});

/// The medals of a user, the own ones for null.
final medalsProvider = FutureProvider.autoDispose.family<List<Medal>?, String?>(
  (ref, userId) async {
    if (userId == null) ref.keepBetweenPages();
    return ref.watch(_activeRepositoryProvider)?.fetchMedals(userId);
  },
);

/// Places by user id of the first three of the last month. Kept, because every
/// avatar asks for it.
final monthWinnersProvider = FutureProvider<Map<String, int>>(
  (ref) async =>
      await ref.watch(_activeRepositoryProvider)?.fetchMonthWinners() ??
      const {},
);
