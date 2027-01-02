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
  String? language;
  bool accepted = false;
  bool otherFinished = false;
  final picks = <int>[];

  @override
  Future<FootballQuizOptions> options() async => FootballQuizOptions.fromJson({
    'hours': 24,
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
      final review = find.text(loc.football_quiz_progress(1, 5));
      await tester.scrollUntilVisible(review, 120);
      await tester.tap(review);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(find.text('$language explanation'), 80);
      expect(find.text('$language explanation'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }
}
