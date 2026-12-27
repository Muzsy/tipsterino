import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';

import '../../data/league_table_repository.dart';
import '../../domain/league_table.dart';

/// Tables and match details are hidden until the server switches them on.
final matchDataEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(appSettingsProvider).valueOrNull?['match_data_enabled'] == 1,
);

/// Null when the build has no Supabase configuration.
final leagueTableRepositoryProvider = Provider<LeagueTableRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseLeagueTableRepository(client);
});

/// Null when the league has no table.
final leagueTableProvider = FutureProvider.autoDispose
    .family<LeagueTable?, int>(
      (ref, leagueId) async =>
          ref.watch(leagueTableRepositoryProvider)?.fetch(leagueId),
    );
