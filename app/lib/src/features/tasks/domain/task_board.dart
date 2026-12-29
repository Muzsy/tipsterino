/// The names are what the server sends.
enum TaskPeriod { day, week }

class GameTask {
  const GameTask({
    required this.id,
    required this.period,
    required this.titles,
    required this.progress,
    required this.target,
    required this.xp,
    required this.isCompleted,
    required this.endsAt,
    this.metric,
    this.isShared = false,
  });

  /// Null for a period that only a newer version of the app knows.
  static GameTask? tryParse(Map<String, dynamic> map) {
    final period = TaskPeriod.values.asNameMap()[map['period']];
    if (period == null) return null;
    return GameTask(
      id: map['id'].toString(),
      period: period,
      titles: {
        'hu': map['title_hu'] as String,
        'en': map['title_en'] as String,
      },
      progress: map['progress'] as int,
      target: map['target'] as int,
      xp: map['xp'] as int,
      isCompleted: map['completed'] as bool,
      endsAt: DateTime.parse(map['ends_at'] as String),
      metric: map['metric'] as String?,
      isShared: map['is_shared'] as bool? ?? false,
    );
  }

  final String id;
  final TaskPeriod period;

  /// By language code. New tasks arrive without a new version of the app.
  final Map<String, String> titles;
  final int progress;
  final int target;
  final int xp;
  final bool isCompleted;
  final DateTime endsAt;

  /// What it counts, see docs/core_logic/xp_and_tasks.md. Null from an older
  /// server.
  final String? metric;

  /// Whether it is about the games with others.
  final bool isShared;

  String title(String languageCode) => titles[languageCode] ?? titles['en']!;
}

/// A one-time task of a new player.
class FirstStep {
  const FirstStep({
    required this.code,
    required this.titles,
    required this.xp,
    required this.isCompleted,
  });

  factory FirstStep.fromMap(Map<String, dynamic> map) => FirstStep(
    code: map['code'] as String,
    titles: {'hu': map['title_hu'] as String, 'en': map['title_en'] as String},
    xp: map['xp'] as int,
    isCompleted: map['completed'] as bool,
  );

  final String code;

  /// By language code.
  final Map<String, String> titles;
  final int xp;
  final bool isCompleted;

  String title(String languageCode) => titles[languageCode] ?? titles['en']!;
}

/// Answer of the `get_tasks` database function. See
/// docs/core_logic/xp_and_tasks.md.
class TaskBoard {
  const TaskBoard({
    required this.xp,
    required this.level,
    required this.levelXp,
    required this.nextLevelXp,
    required this.tasks,
    this.firstSteps = const [],
  });

  factory TaskBoard.fromMap(Map<String, dynamic> map) => TaskBoard(
    xp: map['xp'] as int,
    level: map['level'] as int,
    levelXp: map['level_xp'] as int,
    nextLevelXp: map['next_level_xp'] as int,
    tasks: [
      for (final task in map['tasks'] as List<dynamic>)
        ?GameTask.tryParse(task as Map<String, dynamic>),
    ],
    firstSteps: [
      for (final step in map['first_steps'] as List<dynamic>? ?? const [])
        FirstStep.fromMap(step as Map<String, dynamic>),
    ],
  );

  final int xp;
  final int level;

  /// Where the current and the next level start.
  final int levelXp;
  final int nextLevelXp;

  /// Of today and of this week.
  final List<GameTask> tasks;

  /// Empty when all are done, hidden, or the player is not new.
  final List<FirstStep> firstSteps;

  /// Way to the next level, from 0 to 1.
  double get levelProgress => (xp - levelXp) / (nextLevelXp - levelXp);

  /// The next one to do, today's before the week's.
  GameTask? get next => _open.firstOrNull;

  /// The next one of the user alone, and the next one with others.
  List<GameTask> get nextOfEachKind => [
    ?_open.where((task) => !task.isShared).firstOrNull,
    ?_open.where((task) => task.isShared).firstOrNull,
  ];

  Iterable<GameTask> get _open => TaskPeriod.values
      .expand((period) => tasks.where((task) => task.period == period))
      .where((task) => !task.isCompleted);
}
