import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../../data/matches_filter_store.dart';
import '../../data/matches_repository.dart';
import '../../domain/match.dart';
import '../../domain/matches_filter.dart';

/// Null when the build has no Supabase configuration.
final matchesRepositoryProvider = Provider<MatchesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseMatchesRepository(client);
});

final upcomingMatchesProvider = FutureProvider.autoDispose<List<Match>>((ref) {
  final repository = ref.watch(matchesRepositoryProvider);
  if (repository == null) throw StateError('Supabase is not configured');
  return repository.fetchUpcoming();
});

/// Current time, renewed often enough to close matches while the list is open.
final matchClockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 10), (_) => DateTime.now());
});

final matchesFilterStoreProvider = Provider<MatchesFilterStore>(
  (_) => const MatchesFilterStore(),
);

class MatchesFilterNotifier extends AsyncNotifier<MatchesFilter> {
  @override
  Future<MatchesFilter> build() async {
    try {
      final saved = await ref.watch(matchesFilterStoreProvider).load();
      final day = saved.day;
      if (day != null && day.isBefore(DateUtils.dateOnly(DateTime.now()))) {
        return MatchesFilter(leagueId: saved.leagueId);
      }
      return saved;
    } catch (error) {
      debugPrint('Loading the match filter failed: $error');
      return const MatchesFilter();
    }
  }

  Future<void> set(MatchesFilter filter) async {
    state = AsyncData(filter);
    try {
      await ref.read(matchesFilterStoreProvider).save(filter);
    } catch (error) {
      debugPrint('Saving the match filter failed: $error');
    }
  }
}

final matchesFilterProvider =
    AsyncNotifierProvider<MatchesFilterNotifier, MatchesFilter>(
      MatchesFilterNotifier.new,
    );
