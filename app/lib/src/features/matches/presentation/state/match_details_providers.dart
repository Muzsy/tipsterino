import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../../data/match_details_repository.dart';
import '../../domain/match_details.dart';

/// Null when the build has no Supabase configuration.
final matchDetailsRepositoryProvider = Provider<MatchDetailsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseMatchDetailsRepository(client);
});

/// Null when there is no such match.
final matchDetailsProvider = FutureProvider.autoDispose
    .family<MatchDetails?, int>(
      (ref, fixtureId) async =>
          ref.watch(matchDetailsRepositoryProvider)?.fetch(fixtureId),
    );
