import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/cups_repository.dart';
import '../../domain/cup.dart';

/// Whether cups are switched on, on the server. Nothing of them is on screen
/// until then.
final cupsEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(appSettingsProvider).valueOrNull?['cups_enabled'] == 1,
);

/// Null when Supabase is not configured or nobody is signed in.
final cupsRepositoryProvider = Provider<CupsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseCupsRepository(client);
});

/// Null while cups are switched off: the server refuses every call then.
Future<CupsRepository?> _enabledRepository(Ref ref) async {
  final repository = ref.watch(cupsRepositoryProvider);
  if (repository == null) return null;
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?['cups_enabled'] == 1 ? repository : null;
}

/// Open invitations, unfinished cups and the last finished ones.
final cupsProvider = FutureProvider.autoDispose<List<Cup>>((ref) async {
  ref.keepBetweenPages();
  final repository = await _enabledRepository(ref);
  return await repository?.fetchCups() ?? const [];
});

/// The cups that wait for the user's answer.
final cupInvitationsProvider = Provider.autoDispose<List<Cup>>(
  (ref) => [
    for (final cup in ref.watch(cupsProvider).valueOrNull ?? const <Cup>[])
      if (!cup.hasJoined) cup,
  ],
);

final cupRoundProvider = FutureProvider.autoDispose
    .family<CupRoundTips?, String>((ref, roundId) async {
      final repository = await _enabledRepository(ref);
      return repository?.fetchRound(roundId);
    });

/// The trophies on a profile. Null for the signed-in user.
final cupWinsProvider = FutureProvider.autoDispose
    .family<List<CupTrophy>, String?>((ref, userId) async {
      if (userId == null) ref.keepBetweenPages();
      final repository = await _enabledRepository(ref);
      return await repository?.fetchWins(userId) ?? const [];
    });
