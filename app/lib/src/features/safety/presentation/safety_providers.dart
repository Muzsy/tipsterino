import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../data/safety_repository.dart';

/// Null when the build has no Supabase configuration.
final safetyRepositoryProvider = Provider<SafetyRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  return client == null ? null : SupabaseSafetyRepository(client);
});

final blockedUsersProvider = FutureProvider.autoDispose<List<FriendProfile>>((
  ref,
) async {
  ref.watch(currentUserIdProvider);
  return await ref.watch(safetyRepositoryProvider)?.fetchBlockedUsers() ??
      const [];
});
