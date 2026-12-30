import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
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
