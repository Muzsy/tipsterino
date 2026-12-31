import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/login_screen.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';

import '../support/fake_tasks_repository.dart';

final _now = DateTime.utc(2026, 12, 26, 12);

/// A row of the answer of `get_tasks`.
Map<String, dynamic> _task(
  int id, {
  String period = 'day',
  int progress = 0,
  bool completed = false,
  String? closesAt,
}) => {
  'id': id,
  'closes_at': closesAt,
  'period': period,
  'title_hu': 'Feladat $id',
  'title_en': 'Task $id',
  'progress': progress,
  'target': 3,
  'xp': 20,
  'completed': completed,
  'ends_at': period == 'day'
      ? '2026-12-26T23:00:00+00:00'
      : '2026-12-29T23:00:00+00:00',
};

TaskBoard _board(
  List<Map<String, dynamic>> tasks, {
  List<Map<String, dynamic>> firstSteps = const [],
}) => TaskBoard.fromMap({
  'first_steps': firstSteps,
  'xp': 400,
  'level': 3,
  'level_xp': 300,
  'next_level_xp': 600,
  'tasks': tasks,
});

void main() {
  final loc = AppLocalizationsEn();
  late FakeTasksRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeTasksRepository(_board([]));
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    AuthStatus status = AuthStatus.authenticated,
  }) async {
    tester.view.physicalSize = const Size(1200, 4500);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          tasksRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the level, and the tasks with progress and time left', (
    tester,
  ) async {
    repository.board = _board([
      _task(1, progress: 3, completed: true),
      _task(2, progress: 1),
      _task(3, period: 'week'),
    ]);
    await open(tester, '/tasks');

    expect(find.text(loc.tasks_level(3)), findsOneWidget);
    expect(find.text(loc.tasks_next_level('200')), findsOneWidget);
    expect(find.text('Task 1'), findsOneWidget);
    expect(find.text(loc.tasks_completed), findsOneWidget);
    expect(find.text(loc.tasks_progress(1, 3)), findsOneWidget);
    expect(find.text(loc.tasks_hours_left(11)), findsOneWidget);
    expect(find.text(loc.tasks_days_left(3)), findsOneWidget);
    expect(find.text('+20 XP'), findsNWidgets(3));
  });

  testWidgets('a failed load can be repeated', (tester) async {
    repository.fails = true;
    await open(tester, '/tasks');
    expect(find.text(loc.tasks_load_error), findsOneWidget);
    repository.fails = false;
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.tasks_none), findsOneWidget);
  });

  testWidgets('home shows the next task, and opens all of them', (
    tester,
  ) async {
    repository.board = _board([
      _task(1, period: 'week'),
      _task(2, progress: 3, completed: true),
      _task(3),
    ]);
    await open(tester, '/home');
    expect(find.byType(TaskCard), findsOneWidget);
    expect(find.text('Task 3'), findsOneWidget);

    await tester.tap(find.text(loc.tasks_all));
    await tester.pumpAndSettle();
    expect(find.byType(TaskCard), findsNWidgets(3));
  });

  testWidgets('home says when everything is done', (tester) async {
    repository.board = _board([_task(1, progress: 3, completed: true)]);
    await open(tester, '/home');
    expect(find.text(loc.tasks_all_done), findsOneWidget);
  });

  testWidgets('a closed task says so, and is not offered', (tester) async {
    const past = '2026-12-26T08:00:00+00:00';
    repository.board = _board(
      [
        _task(1, closesAt: past),
        _task(2, closesAt: '2026-12-26T17:00:00+00:00'),
      ],
      firstSteps: [
        {
          'code': 'daily_question',
          'title_hu': 'Lépés',
          'title_en': 'Step',
          'xp': 10,
          'completed': false,
          'closes_at': past,
        },
      ],
    );
    await open(tester, '/tasks');
    expect(find.text(loc.tasks_closed_today), findsOneWidget);
    expect(find.text(loc.tasks_hours_left(5)), findsOneWidget);
    expect(find.text(loc.question_over_today), findsOneWidget);

    await open(tester, '/home');
    expect(find.text('Task 1'), findsNothing);
    expect(find.text('Task 2'), findsOneWidget);

    repository.board = _board([_task(1, closesAt: past)]);
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/home');
    expect(find.byType(TaskCard), findsNothing);
    expect(find.text(loc.tasks_none_left_today), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in', (tester) async {
    await open(tester, '/tasks', status: AuthStatus.unauthenticated);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('the first steps lead a new player, and can be hidden', (
    tester,
  ) async {
    Map<String, dynamic> step(String code, {bool completed = false}) => {
      'code': code,
      'title_hu': 'Lépés $code',
      'title_en': 'Step $code',
      'xp': 20,
      'completed': completed,
    };
    repository.board = _board(
      const [],
      firstSteps: [
        step('ticket', completed: true),
        step('friend'),
        step('new'),
      ],
    );
    await open(tester, '/tasks');
    expect(find.text(loc.tasks_progress(1, 3)), findsOneWidget);
    // One that only a newer version of the app knows leads nowhere.
    await tester.tap(find.text('Step new'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Step friend'));
    await tester.pumpAndSettle();
    expect(
      GoRouter.of(tester.element(find.byType(Scaffold).first)).state.uri.path,
      '/friends',
    );

    await open(tester, '/tasks');
    await tester.tap(find.byTooltip(loc.first_steps_hide));
    await tester.pumpAndSettle();
    expect(find.text(loc.first_steps_title), findsNothing);
  });
}
