import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/leaderboard_repository.dart';
import '../../domain/leaderboard.dart';

/// Null when Supabase is not configured. Only signed-in users can read it.
final leaderboardRepositoryProvider = Provider<LeaderboardRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseLeaderboardRepository(client);
});

/// Null when Supabase is not configured.
final leaderboardProvider = FutureProvider.autoDispose
    .family<Leaderboard?, LeaderboardQuery>((ref, query) async {
      ref.keepBetweenPages();
      // Another user has another own row and other friends.
      ref.watch(currentUserIdProvider);
      return ref.watch(leaderboardRepositoryProvider)?.fetch(query);
    });
