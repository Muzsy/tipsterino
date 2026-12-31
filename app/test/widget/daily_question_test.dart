import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/daily_question/data/daily_question_repository.dart';
import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';
import 'package:tipsterino/src/features/daily_question/presentation/state/daily_question_providers.dart';
import 'package:tipsterino/src/features/daily_question/presentation/widgets/daily_question_block.dart';

final _now = DateTime.utc(2026, 12, 27, 12);

Map<String, dynamic> _question({
  int id = 1,
  String kind = 'both_score',
  List<String> options = const ['yes', 'no'],
  String status = 'open',
  String? correct,
  String? mine,
  String closesAt = '2026-12-27T17:00:00+00:00',
}) => {
  'id': id,
  'kind': kind,
  'options': options,
  'fixture_id': 5,
  'home_team': 'Hosts',
  'away_team': 'Guests',
  'closes_at': closesAt,
  'status': status,
  'correct_answer': correct,
  'my_answer': mine,
};

class _FakeQuestions implements DailyQuestionRepository {
  Map<String, dynamic>? question;
  Map<String, dynamic>? previous;
  int streak = 0;
  List<Map<String, dynamic>> friends = [];
  Object? answerError;
  bool fails = false;
  final answers = <QuestionAnswer>[];

  @override
  Future<DailyQuestionBoard?> fetch() async {
    if (fails) throw Exception('offline');
    return DailyQuestionBoard.fromMap({
      'xp': 10,
      'streak': streak,
      'question': question,
      'previous': previous,
      'friends': friends,
    });
  }

  @override
  Future<DailyQuestionBoard?> answer(int questionId, QuestionAnswer answer) {
    if (answerError case final error?) throw error;
    answers.add(answer);
    question!['my_answer'] = answer.name;
    return fetch();
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late _FakeQuestions questions;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    questions = _FakeQuestions();
  });

  Future<void> pump(WidgetTester tester, {bool isEnabled = true}) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          appSettingsProvider.overrideWith(
            (_) async =>
                AppSettings({'daily_question_enabled': isEnabled ? 1 : 0}),
          ),
          clockProvider.overrideWith((_) => Stream.value(_now)),
          dailyQuestionRepositoryProvider.overrideWithValue(questions),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('one tap answers, and the answer can be changed', (tester) async {
    questions
      ..question = _question()
      ..streak = 3
      ..friends = [
        {'id': 'x', 'nickname': 'Bea', 'avatar_key': 'owl', 'streak': 5},
      ];
    await pump(tester);

    expect(find.text(loc.question_both_score), findsOneWidget);
    expect(find.text(loc.tasks_hours_left(5)), findsOneWidget);
    expect(find.text(loc.question_reward(10)), findsOneWidget);
    expect(find.text(loc.question_streak(3)), findsOneWidget);
    expect(find.text('Bea: 5'), findsOneWidget);

    await tester.tap(find.text(loc.question_yes));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, loc.question_yes), findsOneWidget);
    expect(find.text(loc.question_can_change), findsOneWidget);

    await tester.tap(find.text(loc.question_no));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, loc.question_no), findsOneWidget);
    expect(questions.answers, [QuestionAnswer.yes, QuestionAnswer.no]);
  });

  testWidgets('a question about the teams offers their names', (tester) async {
    questions.question = _question(
      kind: 'more_corners',
      options: ['home', 'draw', 'away'],
    );
    await pump(tester);
    await tester.tap(find.text('Guests'));
    await tester.pumpAndSettle();
    expect(questions.answers, [QuestionAnswer.away]);
    expect(find.text(loc.question_equal), findsOneWidget);
  });

  testWidgets('after the kickoff it waits, then shows the result', (
    tester,
  ) async {
    questions
      ..question = _question(mine: 'yes', closesAt: '2026-12-27T11:00:00+00:00')
      ..previous = _question(
        id: 2,
        kind: 'three_goals',
        status: 'settled',
        correct: 'no',
        mine: 'yes',
      );
    await pump(tester);
    expect(find.text(loc.question_waiting), findsOneWidget);
    await tester.tap(find.text(loc.question_no));
    expect(questions.answers, isEmpty);
    expect(
      find.text(
        loc.question_previous(
          loc.question_three_goals,
          loc.question_wrong(loc.question_no),
        ),
      ),
      findsOneWidget,
    );

    questions.question = _question(
      status: 'settled',
      correct: 'yes',
      mine: 'yes',
    );
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text(loc.question_right(10)), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('a missed question has no buttons, only says that it is over', (
    tester,
  ) async {
    questions.question = _question(closesAt: '2026-12-27T11:00:00+00:00');
    await pump(tester);
    expect(find.text(loc.question_over_today), findsOneWidget);
    expect(find.text(loc.question_yes), findsNothing);
    expect(find.text(loc.question_waiting), findsNothing);

    questions.question = _question(status: 'settled', correct: 'yes');
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text(loc.question_over_today), findsOneWidget);
    expect(find.text(loc.question_yes), findsNothing);
    expect(
      find.text(loc.question_correct_answer(loc.question_yes)),
      findsOneWidget,
    );
  });

  testWidgets('a refused answer is taken back', (tester) async {
    questions
      ..question = _question()
      ..answerError = QuestionClosedException();
    await pump(tester);
    await tester.tap(find.text(loc.question_yes));
    await tester.pumpAndSettle();
    expect(find.text(loc.question_closed), findsOneWidget);
    expect(find.widgetWithText(FilledButton, loc.question_yes), findsNothing);
  });

  testWidgets('hidden while switched off, without a question and with an '
      'unknown one', (tester) async {
    questions.question = _question();
    await pump(tester, isEnabled: false);
    expect(find.text(loc.question_title), findsNothing);

    questions.question = _question(kind: 'something_new');
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text(loc.question_title), findsNothing);
  });

  testWidgets('a failed load can be repeated', (tester) async {
    questions
      ..question = _question()
      ..fails = true;
    await pump(tester);
    expect(find.text(loc.question_title), findsOneWidget);
    questions.fails = false;
    // Other blocks of the home screen have no server here either.
    await tester.tap(
      find.descendant(
        of: find.byType(DailyQuestionBlock),
        matching: find.text(loc.common_retry),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.question_both_score), findsOneWidget);
  });
}
