import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/football_quiz/data/football_quiz_repository.dart';
import 'package:tipsterino/src/features/football_quiz/domain/football_quiz.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_game_screen.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_screen.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

class _Repository implements FootballQuizRepository {
  _Repository({this.machineLeft, this.isMachine = false});

  int? machineLeft;
  final bool isMachine;
  String? language;
  bool accepted = false;
  bool otherFinished = false;
  bool machineStarted = false;
  final picks = <int>[];

  @override
  Future<FootballQuizOptions> options() async => FootballQuizOptions.fromJson({
    'hours': 24,
    if (machineLeft != null) 'machine_left': machineLeft,
    'friends': [
      {'id': 'friend', 'nickname': 'Kati', 'is_here': true},
    ],
  });

  @override
  Future<List<FootballQuizGame>> games() async => [];

  @override
  Future<({String? id, String? reason})> challenge(
    String requestId,
    List<String> friends,
  ) async => (id: 'quiz', reason: null);

  @override
  Future<({String? id, String? reason})> startMachine(String requestId) async {
    machineStarted = true;
    return (id: 'machine-quiz', reason: null);
  }

  @override
  Future<FootballQuizGame> play({
    required String gameId,
    required String language,
    String action = 'read',
    int? position,
    int? choice,
  }) async {
    this.language = language;
    if (action == 'accept') accepted = true;
    if (action == 'answer') {
      expect(position, picks.length);
      picks.add(choice!);
    }
    const options = ['Argentina', 'France', 'Spain', 'Germany'];
    if (isMachine) {
      final isSudden = picks.length == 5;
      final finished = picks.length >= 6;
      final total = picks.length >= 5 ? 6 : 5;
      return FootballQuizGame.fromJson({
        'id': gameId,
        'created_by': 'me',
        'me': 'me',
        'is_machine': true,
        'total_questions': total,
        'sudden_death': isSudden,
        if (isSudden) 'tied_score': 3,
        'created_at': '2030-01-08T12:00:00Z',
        'expires_at': '2030-01-09T12:00:00Z',
        'status': finished ? 'finished' : 'open',
        'players': [
          {
            'id': 'me',
            'is_machine': false,
            'nickname': 'Alex',
            'status': finished ? 'done' : 'playing',
            'score': finished ? 4 : null,
            'xp': finished ? 5 : 0,
          },
          {
            'id': null,
            'is_machine': true,
            'nickname': '',
            'status': finished ? 'done' : 'playing',
            'score': finished ? 3 : null,
          },
        ],
        'answered': picks.length,
        if (picks.isNotEmpty)
          'turns': [
            for (var index = 0; index < picks.length; index++)
              {
                'prompt': '$language question ${index + 1}',
                'options': options,
                'correct': 0,
                'choice': picks[index],
                'machine_choice': index < 3 ? 0 : 1,
                'explanation': '$language explanation',
              },
          ],
        if (!finished)
          'question': {
            'prompt': '$language question ${picks.length + 1}',
            'options': options,
          },
        if (finished)
          'review': [
            for (var index = 0; index < 6; index++)
              {
                'prompt': '$language question ${index + 1}',
                'options': options,
                'correct': 0,
                'choice': picks[index],
                'machine_choice': index < 3 ? 0 : 1,
                'explanation': '$language explanation',
              },
          ],
      });
    }
    final done = picks.length == 5;
    final finished = done && otherFinished;
    return FootballQuizGame.fromJson({
      'id': gameId,
      'created_by': 'friend',
      'me': 'me',
      'created_at': '2030-01-08T12:00:00Z',
      'expires_at': '2030-01-09T12:00:00Z',
      'status': finished ? 'finished' : 'open',
      'players': [
        {
          'id': 'me',
          'nickname': 'Alex',
          'status': done
              ? 'done'
              : accepted
              ? 'playing'
              : 'invited',
          'score': finished ? 5 : null,
        },
        {
          'id': 'friend',
          'nickname': 'Kati',
          'status': finished ? 'done' : 'playing',
          'score': finished ? 2 : null,
        },
      ],
      'answered': picks.length,
      if (accepted && !done)
        'question': {
          'prompt': '$language question ${picks.length + 1}',
          'options': options,
        },
      if (finished)
        'review': [
          for (var index = 0; index < 5; index++)
            {
              'prompt': '$language question ${index + 1}',
              'options': options,
              'correct': 0,
              'choice': picks[index],
              'explanation': '$language explanation',
            },
        ],
    });
  }

  @override
  Future<List<dynamic>> exportQuestions() async => [];

  @override
  Future<int> importQuestions(List<dynamic> questions) async =>
      questions.length;
}

Future<void> _pump(
  WidgetTester tester,
  _Repository repository,
  Widget home, {
  String language = 'en',
  AppLook look = AppLook.stickers,
  Brightness brightness = Brightness.light,
}) async {
  tester.view
    ..physicalSize = const Size(320, 570)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [footballQuizRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.of(look, brightness),
        home: home,
      ),
    ),
  );
  for (var frame = 0; frame < 5; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a challenge needs a selected friend', (tester) async {
    await _pump(tester, _Repository(), const FootballQuizScreen());
    final loc = AppLocalizations.of(
      tester.element(find.byType(FootballQuizScreen)),
    )!;
    final choose = find.widgetWithText(
      FilledButton,
      loc.more_less_choose_friend,
    );
    await tester.scrollUntilVisible(choose, 120);
    expect(tester.widget<FilledButton>(choose).onPressed, isNull);
    expect(find.text(loc.penalty_play), findsNothing);
    final friend = find.text('Kati');
    await tester.ensureVisible(friend);
    await tester.pump();
    await tester.tap(friend);
    await tester.pump();
    final invite = find.widgetWithText(
      FilledButton,
      loc.more_less_play_friends(1),
    );
    expect(tester.widget<FilledButton>(invite).onPressed, isNotNull);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  for (final (language, look, brightness) in const [
    ('hu', AppLook.stickers, Brightness.light),
    ('en', AppLook.arcade, Brightness.dark),
  ]) {
    testWidgets('five shared questions and a delayed result in $language', (
      tester,
    ) async {
      final repository = _Repository();
      await _pump(
        tester,
        repository,
        const FootballQuizGameScreen(gameId: 'quiz'),
        language: language,
        look: look,
        brightness: brightness,
      );
      final loc = AppLocalizations.of(
        tester.element(find.byType(FootballQuizGameScreen)),
      )!;
      final accept = find.text(loc.football_quiz_accept);
      await tester.ensureVisible(accept);
      await tester.tap(accept);
      await tester.pump();
      await tester.pump();
      for (var index = 0; index < 5; index++) {
        expect(find.text('$language question ${index + 1}'), findsOneWidget);
        expect(find.text('$language explanation'), findsNothing);
        await tester.tap(find.text('Argentina'));
        await tester.pump();
        await tester.pump();
      }
      expect(repository.language, language);
      expect(repository.picks, hasLength(5));
      expect(find.text(loc.football_quiz_waiting), findsOneWidget);
      repository.otherFinished = true;
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.text(loc.football_quiz_won), findsOneWidget);
      expect(find.text(loc.more_less_rematch), findsOneWidget);
      expect(find.text(loc.football_quiz_review_toggle(5)), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('machine card shows when enabled and respects daily limit', (
    tester,
  ) async {
    await _pump(
      tester,
      _Repository(machineLeft: 2),
      const FootballQuizScreen(),
    );
    final loc = AppLocalizations.of(
      tester.element(find.byType(FootballQuizScreen)),
    )!;
    final playButton = find.widgetWithText(FilledButton, loc.penalty_play);
    await tester.scrollUntilVisible(playButton, 120);
    expect(tester.widget<FilledButton>(playButton).onPressed, isNotNull);

    await _pump(
      tester,
      _Repository(machineLeft: 0),
      const FootballQuizScreen(),
    );
    expect(find.text(loc.more_less_machine_used), findsOneWidget);
    final disabledPlay = find.widgetWithText(FilledButton, loc.penalty_play);
    expect(tester.widget<FilledButton>(disabledPlay).onPressed, isNull);
  });

  testWidgets(
    'machine game shows solution card with corner Next button, stays until tapped, enters sudden death, and shows clean end screen',
    (tester) async {
      final repository = _Repository(isMachine: true);
      await _pump(
        tester,
        repository,
        const FootballQuizGameScreen(gameId: 'machine-quiz'),
        language: 'hu',
      );
      final loc = AppLocalizations.of(
        tester.element(find.byType(FootballQuizGameScreen)),
      )!;
      for (var index = 0; index < 5; index++) {
        expect(find.text('hu question ${index + 1}'), findsOneWidget);
        await tester.tap(find.text('Argentina'));
        await tester.pump();
        await tester.pump();
        // Solution card replaces question above options and does NOT auto-advance.
        expect(find.text('hu explanation'), findsOneWidget);
        final nextBtn = find.text(loc.football_quiz_next_question);
        expect(nextBtn, findsOneWidget);
        if (index == 0) {
          await tester.pump(const Duration(seconds: 5));
          expect(find.text('hu explanation'), findsOneWidget);
          expect(find.text('hu question 2'), findsNothing);
          // Corner Next button sits above the answer options.
          expect(
            tester.getBottomRight(nextBtn).dy,
            lessThanOrEqualTo(tester.getTopLeft(find.text('Argentina')).dy),
          );
        }
        await tester.tap(nextBtn);
        await tester.pump();
        await tester.pump();
      }
      // Sudden-death break screen between Q5 and Q6.
      expect(find.text(loc.more_less_next_extra), findsOneWidget);
      final goExtra = find.widgetWithText(FilledButton, loc.more_less_go_extra);
      await tester.scrollUntilVisible(goExtra, 120);
      await tester.ensureVisible(goExtra);
      await tester.pump();
      await tester.tap(goExtra);
      await tester.pump();
      await tester.pump();

      // Sudden-death Q6 -> solution card with See result button -> clean end screen.
      expect(find.text('hu question 6'), findsOneWidget);
      await tester.tap(find.text('Argentina'));
      await tester.pump();
      await tester.pump();
      expect(find.text('hu explanation'), findsOneWidget);
      final seeResult = find.text(loc.football_quiz_see_result);
      expect(seeResult, findsOneWidget);
      await tester.tap(seeResult);
      await tester.pump();
      await tester.pump();

      expect(find.text(loc.machine_status_won), findsOneWidget);
      expect(find.text(loc.penalty_score(4, 3)), findsWidgets);
      expect(find.text(loc.more_less_rematch), findsOneWidget);
      expect(find.text(loc.more_less_other_opponent), findsOneWidget);
      expect(find.text(loc.football_quiz_review_toggle(6)), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wide desktop layout places options beside the question and solution card', (
    tester,
  ) async {
    final repository = _Repository(isMachine: true);
    tester.view
      ..physicalSize = const Size(760, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [footballQuizRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.of(AppLook.comic, Brightness.light),
          home: const FootballQuizGameScreen(gameId: 'machine-wide'),
        ),
      ),
    );
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final loc = AppLocalizations.of(
      tester.element(find.byType(FootballQuizGameScreen)),
    )!;
    // Question card sits on the left, options on the right.
    final promptRect = tester.getRect(find.text('hu question 1'));
    final optRect = tester.getRect(find.text('Argentina'));
    expect(optRect.left, greaterThan(promptRect.right));

    await tester.tap(find.text('Argentina'));
    await tester.pump();
    await tester.pump();
    // Solution card stays on the left, Next button inside it to the left of options.
    final nextBtn = find.text(loc.football_quiz_next_question);
    expect(nextBtn, findsOneWidget);
    expect(tester.getRect(nextBtn).right, lessThan(optRect.left));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
