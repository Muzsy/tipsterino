import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/surprises_repository.dart';
import '../../domain/surprise.dart';

/// Null when Supabase is not configured or nobody is signed in.
final surprisesRepositoryProvider = Provider<SurprisesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseSurprisesRepository(client);
});

final surprisesEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.valueOrNull?['surprises_enabled'] == 1,
    ),
  ),
);

/// The date where the user is, null until the clock has started.
final todayProvider = Provider.autoDispose<DateTime?>(
  (ref) => ref.watch(
    clockProvider.select((clock) {
      final now = clock.valueOrNull?.toLocal();
      return now == null ? null : DateTime(now.year, now.month, now.day);
    }),
  ),
);

/// The line of today in a language, null on most days. Nobody misses it, so an
/// error is not shown.
final dayNoteProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  locale,
) async {
  final repository = ref.watch(surprisesRepositoryProvider);
  final today = ref.watch(todayProvider);
  if (repository == null ||
      today == null ||
      !ref.watch(surprisesEnabledProvider)) {
    return null;
  }
  try {
    return await repository.dayNote(today, locale);
  } catch (error) {
    debugPrint('Loading the line of the day failed: $error');
    return null;
  }
});

/// How many times the user has found [surprise], this one included. Without the
/// server it is 0, and what comes only once is kept for later.
Future<int> findSurprise(WidgetRef ref, Surprise surprise) async {
  try {
    return await ref.read(surprisesRepositoryProvider)?.find(surprise) ?? 0;
  } catch (error) {
    debugPrint('Counting a surprise failed: $error');
    return 0;
  }
}
