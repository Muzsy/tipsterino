import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/task_board.dart';

abstract class TasksRepository {
  Future<TaskBoard> fetch();
}

class SupabaseTasksRepository implements TasksRepository {
  const SupabaseTasksRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<TaskBoard> fetch() async =>
      TaskBoard.fromMap(await _client.rpc<Map<String, dynamic>>('get_tasks'));
}
