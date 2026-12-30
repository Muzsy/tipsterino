import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/tasks_repository.dart';
import '../../domain/task_board.dart';

/// Null when Supabase is not configured or nobody is signed in.
final tasksRepositoryProvider = Provider<TasksRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseTasksRepository(client);
});

/// Null when Supabase is not configured or nobody is signed in.
final taskBoardProvider = FutureProvider.autoDispose<TaskBoard?>((ref) async {
  ref.keepBetweenPages();
  return ref.watch(tasksRepositoryProvider)?.fetch();
});
