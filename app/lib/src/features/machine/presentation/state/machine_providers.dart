import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/machine_repository.dart';
import '../../domain/machine_round.dart';

/// Null when Supabase is not configured or nobody is signed in.
final machineRepositoryProvider = Provider<MachineRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseMachineRepository(client);
});

/// The latest round. Null before the first one and while switched off.
final machineRoundProvider = FutureProvider.autoDispose<MachineRound?>((
  ref,
) async {
  final repository = ref.watch(machineRepositoryProvider);
  if (repository == null) return null;
  final settings = await ref.watch(appSettingsProvider.future);
  return settings?['machine_enabled'] == 1 ? repository.fetch() : null;
});
