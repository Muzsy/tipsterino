import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/profile_repository.dart';
import '../../domain/user_profile.dart';

/// Null when Supabase is not configured or nobody is signed in.
final profileRepositoryProvider = Provider<ProfileRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseProfileRepository(client);
});

/// The profile of a user, the own one for null. The value is null when the
/// profile cannot be seen.
final profileProvider = FutureProvider.autoDispose
    .family<UserProfile?, String?>((ref, userId) async {
      if (userId == null) ref.keepBetweenPages();
      return ref.watch(profileRepositoryProvider)?.fetch(userId);
    });
