import 'package:tipsterino/src/features/tasks/data/tasks_repository.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';

class FakeTasksRepository implements TasksRepository {
  FakeTasksRepository(this.board);

  TaskBoard board;
  bool fails = false;

  @override
  Future<TaskBoard> fetch() async {
    if (fails) throw Exception('offline');
    return board;
  }

  @override
  Future<void> hideFirstSteps() async {
    if (fails) throw Exception('offline');
    board = TaskBoard(
      xp: board.xp,
      level: board.level,
      levelXp: board.levelXp,
      nextLevelXp: board.nextLevelXp,
      tasks: board.tasks,
    );
  }
}
