import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/daily_question/data/daily_question_repository.dart';
import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';
import 'package:tipsterino/src/features/daily_question/presentation/state/daily_question_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/weekly_leaderboard_block.dart';
import 'package:tipsterino/src/features/machine/domain/machine_round.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/match_feed/presentation/widgets/match_feed_block.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/home_games.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/play_game_tile.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/features/teams/domain/team_match.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

import '../support/app_fonts.dart';
import '../support/fake_challenges_repository.dart';
import '../support/fake_tasks_repository.dart';
import '../support/fake_team_chat_repository.dart';
import '../support/fake_teams_repository.dart';

/// Before the deadline of the games.
final _before = DateTime.utc(2030, 1, 9, 12);

GameTask _task(
  String metric, {
  bool isShared = false,
  bool isCompleted = false,
}) => GameTask(
  id: metric,
  period: isShared ? TaskPeriod.week : TaskPeriod.day,
  titles: {'en': 'Do $metric'},
  progress: 0,
  target: 2,
  xp: 30,
  isCompleted: isCompleted,
  endsAt: DateTime.utc(2030, 1, 14),
  metric: metric,
  isShared: isShared,
);

MachineRound _round({bool hasTipped = false, String? closedAt}) =>
    MachineRound.fromMap({
      'round_id': 'r1',
      'closes_at': '2030-01-10T16:58:00+00:00',
      'closed_at': closedAt,
      'win_xp': 30,
      'my_points': 4,
      'machine_points': 2,
      'has_tipped': hasTipped,
      'result': closedAt != null && hasTipped ? 'won' : null,
      'record': {'won': 0, 'draw': 0, 'lost': 0},
      'matches': [testChallengeMatch(1)],
    });

class _FakeQuestions implements DailyQuestionRepository {
  String? mine;

  @override
  Future<DailyQuestionBoard?> fetch() async => DailyQuestionBoard.fromMap({
    'xp': 10,
    'streak': 0,
    'question': {
      'id': 1,
      'kind': 'both_score',
      'options': ['yes', 'no'],
      'home_team': 'Hosts',
      'away_team': 'Guests',
      'closes_at': '2030-01-09T17:00:00+00:00',
      'status': 'open',
      'correct_answer': null,
      'my_answer': mine,
    },
    'previous': null,
    'friends': <Map<String, dynamic>>[],
  });

  @override
  Future<DailyQuestionBoard?> answer(int questionId, QuestionAnswer answer) {
    mine = answer.name;
    return fetch();
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late FakeTeamsRepository teams;
  late FakeChallengesRepository challenges;
  late FakeTasksRepository tasks;
  late FakeTeamChatRepository chat;
  MachineRound? round;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    teams = FakeTeamsRepository()..team = testTeam();
    challenges = FakeChallengesRepository();
    tasks = FakeTasksRepository(
      TaskBoard(
        xp: 0,
        level: 1,
        levelXp: 0,
        nextLevelXp: 100,
        tasks: [_task('hits'), _task('games', isShared: true)],
      ),
    );
    round = null;
    chat = FakeTeamChatRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    DateTime? now,
    int hub = 1,
    bool quickGames = false,
    bool catalogue = false,
    Size size = const Size(390, 4000),
    DisplaySettings display = const DisplaySettings(locale: Locale('en')),
  }) async {
    await loadAppFonts(tester);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          initialDisplaySettingsProvider.overrideWithValue(display),
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          currentUserIdProvider.overrideWithValue('me'),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'play_tab_enabled': 1,
              'play_hub_enabled': hub,
              'machine_enabled': 1,
              'machine_games_enabled': 1,
              'teams_enabled': 1,
              'daily_question_enabled': 1,
              'quick_games_catalog_enabled': catalogue ? 1 : 0,
              if (quickGames) ...{
                'card_battle_enabled': 1,
                'more_less_enabled': 1,
                'penalty_duels_enabled': 1,
                'football_quiz_enabled': 1,
              },
            }),
          ),
          clockProvider.overrideWith((_) => Stream.value(now ?? _before)),
          teamsRepositoryProvider.overrideWithValue(teams),
          teamChatRepositoryProvider.overrideWithValue(chat),
          challengesRepositoryProvider.overrideWithValue(challenges),
          tasksRepositoryProvider.overrideWithValue(tasks),
          dailyQuestionRepositoryProvider.overrideWithValue(_FakeQuestions()),
          machineRoundProvider.overrideWith((_) async => round),
          machineGamesProvider.overrideWith((_) async => const []),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder tile(String title) => find.widgetWithText(PlayGameTile, title);
  String location(WidgetTester tester) => GoRouter.of(
    tester.element(find.byType(Scaffold).last),
  ).state.uri.toString();

  testWidgets('the home screen has the team match until the user tips, and its '
      'result for two days', (tester) async {
    teams.match = testTeamMatch();
    await pump(tester);
    expect(tile(loc.teams_match), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, loc.play_tip));
    expect(location(tester), '/team/tips');

    teams.match = testTeamMatch(iTipped: true);
    await pump(tester);
    expect(find.byType(PlayGameTile), findsNothing);

    teams.match = testTeamMatch(iTipped: true, result: 'won');
    await pump(tester, now: DateTime.utc(2030, 1, 15));
    expect(tile(loc.teams_match), findsOneWidget);
    await pump(tester, now: DateTime.utc(2030, 1, 16));
    expect(find.byType(PlayGameTile), findsNothing);
  });

  testWidgets('one offer while nothing waits', (tester) async {
    await pump(tester);
    expect(find.text(loc.play_machine_any_time), findsOneWidget);

    round = _round();
    await pump(tester);
    expect(tile(loc.play_machine_week), findsOneWidget);
    expect(find.text(loc.play_machine_any_time), findsNothing);
  });

  testWidgets('the home screen starts with what can be played', (tester) async {
    teams.match = testTeamMatch();
    round = _round();
    challenges
      ..open = [for (var i = 0; i < 4; i++) testChallenge('c$i')]
      ..closed = [
        testChallenge(
          'won',
          status: 'finished',
          result: 'won',
          closedAt: '2030-01-08T20:00:00Z',
        ),
      ];
    await pump(tester);

    void expectOrder(List<Finder> finders) {
      final tops = [for (final f in finders) tester.getTopLeft(f).dy];
      expect(tops, [...tops]..sort());
      expect(tops.toSet(), hasLength(tops.length));
    }

    // One of the four challenges is only on the Play tab.
    expect(find.widgetWithText(FilledButton, loc.play_tip), findsNWidgets(5));
    expectOrder([
      find.text(loc.play_waiting),
      find.text(loc.question_title),
      find.text(loc.tasks_title),
      find.text(loc.home_today_matches),
      find.text(loc.play_results),
      find.byType(WeeklyLeaderboardBlock),
    ]);

    await tap(tester, find.text(loc.question_yes));
    expect(find.text(loc.question_moved), findsOneWidget);
    expectOrder([
      find.text(loc.play_results),
      find.text(loc.question_title),
      find.byType(MatchFeedBlock),
    ]);
    expect(
      tester.getTopLeft(find.byType(WeeklyLeaderboardBlock)).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byType(MatchFeedBlock)).dy,
      ),
    );
  });

  testWidgets('a failed kind can be loaded again, and there is no offer', (
    tester,
  ) async {
    challenges.fails = true;
    await pump(tester);
    expect(find.text(loc.play_machine_any_time), findsNothing);
    final retry = find.descendant(
      of: find.byType(HomeWaitingGames),
      matching: find.text(loc.common_retry),
    );
    challenges
      ..fails = false
      ..open = [testChallenge('c')];
    await tap(tester, retry);
    expect(retry, findsNothing);
    expect(tile(loc.play_challenged('Zsófi')), findsOneWidget);
  });

  testWidgets('the hub sorts the games by what the user has to do', (
    tester,
  ) async {
    teams.match = testTeamMatch(iTipped: true);
    round = _round();
    challenges
      ..open = [
        testChallenge('mine', isChallenger: true),
        testChallenge('theirs'),
      ]
      ..closed = [
        testChallenge(
          'won',
          status: 'finished',
          result: 'won',
          closedAt: '2030-01-08T20:00:00Z',
        ),
        testChallenge(
          'declined',
          status: 'declined',
          closedAt: '2030-01-08T20:00:00Z',
        ),
      ];
    await pump(tester);
    await tap(tester, find.text(loc.playTab));

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final running = top(find.text(loc.play_running));
    final results = top(find.text(loc.play_results));
    expect(find.byType(PlayGameTile), findsNWidgets(5));
    expect(find.widgetWithText(FilledButton, loc.play_tip), findsNWidgets(2));
    expect(top(tile(loc.play_machine_week)), lessThan(running));
    expect(top(tile(loc.teams_match)), inExclusiveRange(running, results));
    expect(
      top(find.text(loc.challenges_result_won('Zsófi'))),
      greaterThan(results),
    );
    // The result alone says who it was against, only the running and the
    // declined one have a title.
    expect(find.text(loc.challenges_versus('Zsófi')), findsOneWidget);

    await tap(tester, find.text(loc.play_chat));
    expect(location(tester), '/team/chat');
  });

  testWidgets('the number of unread team messages is beside the text', (
    tester,
  ) async {
    chat.unread = 12;
    await pump(tester);
    await tap(tester, find.text(loc.playTab));

    final button = find.widgetWithText(TextButton, loc.play_chat);
    final number = tester.getRect(
      find.descendant(of: button, matching: find.byType(Badge)),
    );
    expect(number.overlaps(tester.getRect(find.text(loc.play_chat))), isFalse);
    expect(
      number.overlaps(
        tester.getRect(
          find.descendant(of: button, matching: find.byType(Icon)),
        ),
      ),
      isFalse,
    );
  });

  testWidgets('the hub says when no challenge is left for today', (
    tester,
  ) async {
    challenges.left = 0;
    await pump(tester);
    await tap(tester, find.text(loc.playTab));
    expect(find.text(loc.play_new_friend_used), findsOneWidget);
    await tap(tester, find.text(loc.play_new_friend));
    expect(location(tester), '/play');

    // A declined one gives its place back, and its notice reloads the list.
    challenges.left = 1;
    ProviderScope.containerOf(
      tester.element(find.byType(TipsterinoApp)),
    ).invalidate(challengesProvider);
    await tester.pumpAndSettle();
    await tap(tester, find.text(loc.play_new_friend));
    expect(location(tester), '/challenges/new');
  });

  testWidgets('the tab starts with the new games while nothing waits', (
    tester,
  ) async {
    teams.match = testTeamMatch(iTipped: true);
    await pump(tester);
    await tap(tester, find.text(loc.playTab));
    expect(find.text(loc.play_waiting), findsNothing);
    expect(
      tester.getTopLeft(find.text(loc.play_new)).dy,
      lessThan(tester.getTopLeft(find.text(loc.play_running)).dy),
    );
    await tap(tester, find.text(loc.play_new_machine));
    expect(location(tester), startsWith('/machine/'));
  });

  testWidgets('a task opens the place where it can be done', (tester) async {
    await pump(tester);
    await tap(tester, find.text(loc.playTab));
    expect(find.text(loc.tasks_kind_shared), findsOneWidget);
    await tap(tester, find.widgetWithText(TaskCard, 'Do games'));
    expect(location(tester), '/machine');

    tasks.board = TaskBoard(
      xp: 0,
      level: 1,
      levelXp: 0,
      nextLevelXp: 100,
      tasks: [_task('from_a_newer_server')],
    );
    await pump(tester);
    await tap(tester, find.text(loc.playTab));
    await tap(tester, find.widgetWithText(TaskCard, 'Do from_a_newer_server'));
    expect(location(tester), '/play');
  });

  testWidgets('the finished games of every kind are together', (tester) async {
    round = _round(hasTipped: true, closedAt: '2030-01-05T20:00:00Z');
    teams.past = [
      TeamMatchScore.fromMap({
        'round_id': 'old',
        'closed_at': '2030-01-06T20:00:00Z',
        'my_points': 3,
        'their_points': 2,
        'opponent_kind': 'team',
        'opponent_name': 'Iroda FC',
        'result': 'won',
      }),
    ];
    await pump(tester);
    await tap(tester, find.text(loc.playTab));
    await tap(tester, find.text(loc.play_closed));
    expect(find.text(loc.teams_versus('Iroda FC')), findsOneWidget);
    expect(tile(loc.machine_status_won_xp(30)), findsOneWidget);
  });

  testWidgets('the friends are on the title bar, not on the profile', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, find.text(loc.profileTab));
    expect(find.text(loc.friends_title), findsNothing);
    expect(find.text(loc.tasks_title), findsNothing);
    await tap(tester, find.byTooltip(loc.friends_title));
    expect(location(tester), '/friends');
  });

  testWidgets('switched off, everything is where it was', (tester) async {
    teams.match = testTeamMatch(iTipped: true);
    await pump(tester, hub: 0);
    expect(find.text(loc.teams_match), findsOneWidget);
    expect(find.byTooltip(loc.friends_title), findsNothing);
    await tap(tester, find.text(loc.playTab));
    expect(find.text(loc.play_new), findsNothing);
    expect(find.text(loc.challenges_new), findsOneWidget);
    await tap(tester, find.text(loc.profileTab));
    expect(find.text(loc.friends_title), findsOneWidget);
    expect(find.text(loc.tasks_title), findsOneWidget);
  });

  Future<void> settleQuickGames(WidgetTester tester) async {
    for (var index = 0; index < 6; index++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'quick games fit in one preview row and keep their order on back',
    (tester) async {
      await pump(
        tester,
        quickGames: true,
        catalogue: true,
        size: const Size(320, 675),
      );
      final router = GoRouter.of(tester.element(find.byType(Scaffold).last));
      router.go('/play');
      await settleQuickGames(tester);

      final titles = {
        loc.card_battle_title,
        loc.more_less_title,
        loc.penalty_title,
        loc.football_quiz_title,
      };
      List<ScenePoster> posters() => tester
          .widgetList<ScenePoster>(find.byType(ScenePoster))
          .where((poster) => titles.contains(poster.title))
          .toList();
      String featured() =>
          posters().singleWhere((poster) => !poster.compact).title;

      final allGames = find.text(loc.play_all_quick_games);
      await tester.ensureVisible(allGames);
      await settleQuickGames(tester);
      final ordering = posters().map((poster) => poster.title).toList();
      expect(ordering.toSet(), titles);
      expect(ordering, hasLength(4));
      final firstFeatured = featured();
      final small = find.byWidgetPredicate(
        (widget) => widget is ScenePoster && widget.compact,
      );
      expect(small, findsNWidgets(3));
      final smallTops = [
        for (var index = 0; index < 3; index++)
          tester.getTopLeft(small.at(index)).dy,
      ];
      expect(smallTops.toSet(), hasLength(1));
      expect(tester.getRect(small.last).right, lessThanOrEqualTo(320));
      final buttonPosition = tester.getCenter(allGames);

      await tester.tap(allGames);
      await settleQuickGames(tester);
      expect(location(tester), '/play/quick-games');
      expect(posters().map((poster) => poster.title).toSet(), titles);
      expect(posters().every((poster) => poster.compact), isTrue);
      await tester.tap(find.byType(BackButton));
      await settleQuickGames(tester);
      expect(location(tester), '/play');
      expect(posters().map((poster) => poster.title), ordering);
      expect(tester.getCenter(allGames).dy, closeTo(buttonPosition.dy, 1));

      router.go('/home');
      await settleQuickGames(tester);
      router.go('/play');
      await settleQuickGames(tester);
      expect(featured(), isNot(firstFeatured));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the quick games catalogue follows its own switch', (
    tester,
  ) async {
    await pump(tester, quickGames: true);
    GoRouter.of(
      tester.element(find.byType(Scaffold).last),
    ).go('/play/quick-games');
    await settleQuickGames(tester);
    expect(location(tester), '/play');
    expect(find.text(loc.play_all_quick_games), findsNothing);
    expect(find.text(loc.play_quick_games), findsOneWidget);
  });

  testWidgets('fits in every look on a small phone', (tester) async {
    teams.match = testTeamMatch();
    round = _round();
    challenges.open = [testChallenge('c')];
    teams.invitations = [testTeamInvitation('Nagyon_Hosszu_Nevu', 'Csapat')];
    for (final look in AppLook.values) {
      await pump(
        tester,
        size: const Size(320, 3000),
        display: DisplaySettings(locale: const Locale('hu'), look: look),
      );
      await tap(tester, find.text('Játék'));
      expect(tester.takeException(), isNull, reason: look.name);
    }
  });
}
