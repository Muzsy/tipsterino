import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/football_quiz/data/football_quiz_repository.dart';
import 'package:tipsterino/src/features/football_quiz/domain/football_quiz.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_providers.dart';
import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_screen.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

class _Repository implements FootballQuizRepository {
  String? language;
  final picks = <int>[];

  @override
  Future<FootballQuizRound> start(String language) async {
    this.language = language;
    return FootballQuizRound(
      id: 'round',
      questions: List.generate(
        5,
        (index) => FootballQuizQuestion(
          prompt: '$language question ${index + 1}',
          options: const ['Argentina', 'France', 'Spain', 'Germany'],
        ),
      ),
      answered: 0,
      score: 0,
    );
  }

  @override
  Future<FootballQuizAnswer> answer({
    required String roundId,
    required int position,
    required int choice,
    required String language,
  }) async {
    expect(position, picks.length);
    picks.add(choice);
    return FootballQuizAnswer(
      choice: choice,
      correct: 0,
      explanation: '$language explanation',
      score: picks.where((choice) => choice == 0).length,
    );
  }

  @override
  Future<List<dynamic>> exportQuestions() async => [];

  @override
  Future<int> importQuestions(List<dynamic> questions) async =>
      questions.length;
}

void main() {
  for (final (language, look, brightness) in const [
    ('hu', AppLook.stickers, Brightness.light),
    ('en', AppLook.arcade, Brightness.dark),
  ]) {
    testWidgets('a complete round fits on a small phone in $language', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 570)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _Repository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            footballQuizRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.of(look, brightness),
            home: const FootballQuizScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.language, language);
      final loc = AppLocalizations.of(
        tester.element(find.byType(FootballQuizScreen)),
      )!;
      for (var index = 0; index < 5; index++) {
        expect(find.text('$language question ${index + 1}'), findsOneWidget);
        expect(find.text('$language explanation'), findsNothing);
        final correct = index.isEven;
        await tester.tap(find.text(correct ? 'Argentina' : 'France'));
        await tester.pumpAndSettle();
        expect(find.text('$language explanation'), findsOneWidget);
        if (!correct) {
          final selected = find.text('France');
          final text = tester.widget<Text>(selected);
          final colors = Theme.of(tester.element(selected)).colorScheme;
          expect(text.style?.color, colors.onErrorContainer);
        }
        expect(
          find.text(
            correct ? loc.football_quiz_correct : loc.football_quiz_incorrect,
          ),
          findsOneWidget,
        );
        final next = find.text(
          index == 4 ? loc.football_quiz_result : loc.football_quiz_next,
        );
        await tester.tap(next);
        await tester.pumpAndSettle();
      }
      expect(find.text(loc.football_quiz_score(3, 5)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
