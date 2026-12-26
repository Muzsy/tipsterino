import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/teams_repository.dart';
import '../../domain/team.dart';
import '../../domain/team_match.dart';

/// Whether teams are switched on, on the server. Nothing of them is on screen
/// until then.
final teamsEnabledProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(currentUserIdProvider) != null &&
      ref.watch(appSettingsProvider).valueOrNull?['teams_enabled'] == 1,
);

/// Null when Supabase is not configured or nobody is signed in.
final teamsRepositoryProvider = Provider<TeamsRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseTeamsRepository(client);
});

/// Null while teams are switched off: the server refuses every call then.
Future<TeamsRepository?> _enabledRepository(Ref ref) async {
  final repository = ref.watch(teamsRepositoryProvider);
  if (repository == null) return null;
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?['teams_enabled'] == 1 ? repository : null;
}

/// Null without a team.
final teamProvider = FutureProvider.autoDispose<Team?>((ref) async {
  final repository = await _enabledRepository(ref);
  return repository?.fetchTeam();
});

/// The latest weekly match of the user's team.
final teamMatchProvider = FutureProvider.autoDispose<TeamMatch?>((ref) async {
  final repository = await _enabledRepository(ref);
  return repository?.fetchMatch();
});

final teamInviteCodeProvider = FutureProvider.autoDispose<String>((ref) {
  final repository = ref.watch(teamsRepositoryProvider);
  if (repository == null) throw StateError('Supabase is not configured');
  return repository.fetchInviteCode();
});
