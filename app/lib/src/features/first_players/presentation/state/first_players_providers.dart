import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/first_players_repository.dart';

/// Null when Supabase is not configured or nobody is signed in.
final firstPlayersRepositoryProvider = Provider<FirstPlayersRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseFirstPlayersRepository(client);
});

/// Whether it waits for the user in the ice, null when they have not got it.
/// Asked with the switch off too: it only stops new ones.
final myFirstPlayerProvider = FutureProvider.autoDispose<bool?>((ref) async {
  ref.keepBetweenPages();
  return ref.watch(firstPlayersRepositoryProvider)?.fetchMine();
});

/// Whether a user has the badge.
final isFirstPlayerProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  userId,
) async {
  if (userId == ref.watch(currentUserIdProvider)) ref.keepBetweenPages();
  final repository = ref.watch(firstPlayersRepositoryProvider);
  return await repository?.hasBadge(userId) ?? false;
});
