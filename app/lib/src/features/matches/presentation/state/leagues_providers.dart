import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../../data/leagues_repository.dart';
import '../../domain/league.dart';
import '../../domain/match.dart';
import 'own_leagues_provider.dart';

/// Null when the build has no Supabase configuration.
final leaguesRepositoryProvider = Provider<LeaguesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseLeaguesRepository(client);
});

/// Empty when they could not be loaded: the matches are shown without them.
final leaguesProvider = FutureProvider.autoDispose<List<League>>((ref) async {
  ref.keepBetweenPages();
  try {
    return await ref.watch(leaguesRepositoryProvider)?.fetchAll() ?? const [];
  } catch (error) {
    debugPrint('Loading the leagues failed: $error');
    return const [];
  }
});

/// Splits leagues into the user's own ones, the others, and the reserve ones that
/// fill the days with few matches.
class LeagueSplit {
  const LeagueSplit(this.leagues, this._own);

  /// By id. Empty when they could not be loaded.
  final Map<int, League> leagues;

  /// Null when nothing is known about them: then every league is an own one.
  final Set<int>? _own;

  bool isReserve(int leagueId) => leagues[leagueId]?.isReserve ?? false;

  bool isOwn(int leagueId) =>
      !isReserve(leagueId) && (_own?.contains(leagueId) ?? true);

  /// Every part keeps the order of [matches].
  ({List<Match> own, List<Match> others, List<Match> extra}) split(
    Iterable<Match> matches,
  ) => (
    own: [
      for (final match in matches)
        if (isOwn(match.leagueId)) match,
    ],
    others: [
      for (final match in matches)
        if (!isOwn(match.leagueId) && !isReserve(match.leagueId)) match,
    ],
    extra: [
      for (final match in matches)
        if (isReserve(match.leagueId)) match,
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
