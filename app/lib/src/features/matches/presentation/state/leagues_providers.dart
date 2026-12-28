import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../../data/leagues_repository.dart';
import '../../data/own_leagues_store.dart';
import '../../domain/league.dart';
import '../../domain/match.dart';

/// Null when the build has no Supabase configuration.
final leaguesRepositoryProvider = Provider<LeaguesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseLeaguesRepository(client);
});

/// Empty when they could not be loaded: the matches are shown without them.
final leaguesProvider = FutureProvider.autoDispose<List<League>>((ref) async {
  try {
    return await ref.watch(leaguesRepositoryProvider)?.fetchAll() ?? const [];
  } catch (error) {
    debugPrint('Loading the leagues failed: $error');
    return const [];
  }
});

final ownLeaguesStoreProvider = Provider<OwnLeaguesStore>(
  (_) => const OwnLeaguesStore(),
);

/// What the user chose, null until then.
class OwnLeaguesNotifier extends AsyncNotifier<Set<int>?> {
  @override
  Future<Set<int>?> build() async {
    try {
      return await ref.watch(ownLeaguesStoreProvider).load();
    } catch (error) {
      debugPrint('Loading the own leagues failed: $error');
      return null;
    }
  }

  Future<void> set(Set<int> leagueIds) async {
    state = AsyncData(leagueIds);
    try {
      await ref.read(ownLeaguesStoreProvider).save(leagueIds);
    } catch (error) {
      debugPrint('Saving the own leagues failed: $error');
    }
  }
}

final ownLeaguesProvider = AsyncNotifierProvider<OwnLeaguesNotifier, Set<int>?>(
  OwnLeaguesNotifier.new,
);

/// Splits leagues into the user's own ones and the others.
class LeagueSplit {
  const LeagueSplit(this.leagues, this._own);

  /// By id. Empty when they could not be loaded.
  final Map<int, League> leagues;

  /// Null when nothing is known about them: then every league is an own one.
  final Set<int>? _own;

  bool isOwn(int leagueId) => _own?.contains(leagueId) ?? true;

  /// The matches of the own leagues first, both parts in their old order.
  ({List<Match> own, List<Match> others}) split(Iterable<Match> matches) => (
    own: [
      for (final match in matches)
        if (isOwn(match.leagueId)) match,
    ],
    others: [
      for (final match in matches)
        if (!isOwn(match.leagueId)) match,
    ],
  );
}

/// Null while loading, so that no list jumps when the leagues arrive.
final leagueSplitProvider = Provider.autoDispose<LeagueSplit?>((ref) {
  final leagues = ref.watch(leaguesProvider).valueOrNull;
  final chosen = ref.watch(ownLeaguesProvider);
  if (leagues == null || !chosen.hasValue) return null;
  return LeagueSplit(
    {for (final league in leagues) league.id: league},
    chosen.value ??
        (leagues.isEmpty
            ? null
            : {
                for (final league in leagues)
                  if (league.isFeatured) league.id,
              }),
  );
});
