import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/match_questions_repository.dart';

/// Null when Supabase is not configured or nobody is signed in.
final matchQuestionsRepositoryProvider = Provider<MatchQuestionsRepository?>((
  ref,
) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseMatchQuestionsRepository(client);
});
