import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/challenges_repository.dart';
import '../../domain/challenge.dart';

/// Null when Supabase is not configured or nobody is signed in.
final challengesRepositoryProvider = Provider<ChallengesRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseChallengesRepository(client);
});

/// The user's challenges: closed ones for true, open ones for false.
final challengesProvider = FutureProvider.autoDispose
    .family<List<Challenge>, bool>(
      (ref, closed) async =>
          await ref
              .watch(challengesRepositoryProvider)
              ?.fetchAll(closed: closed) ??
          const [],
    );

/// Null when the user has no such challenge.
final challengeProvider = FutureProvider.autoDispose.family<Challenge?, String>(
  (ref, id) async => ref.watch(challengesRepositoryProvider)?.fetch(id),
);
