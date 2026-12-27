import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';

/// A question about a match of a challenge or of the weekly team match. See
/// docs/core_logic/match_questions.md.
class MatchQuestion {
  const MatchQuestion({
    required this.id,
    required this.kind,
    required this.options,
    required this.fixtureId,
    required this.points,
    required this.status,
    required this.correctAnswer,
    required this.myAnswer,
    required this.theirAnswer,
  });

  /// The ones that this version can ask. Null from an older server.
  static List<MatchQuestion> listFrom(List<dynamic>? rows) {
    final answers = QuestionAnswer.values.asNameMap();
    return [
      for (final row in (rows ?? const []).cast<Map<String, dynamic>>())
        if (QuestionKind.tryParse(row['kind']) case final kind?)
          MatchQuestion(
            id: row['id'] as int,
            kind: kind,
            options: [
              for (final option in row['options'] as List<dynamic>)
                answers[option as String]!,
            ],
            fixtureId: row['fixture_id'] as int,
            points: (row['points'] as num).toDouble(),
            status: QuestionStatus.fromCode(row['status'] as String),
            correctAnswer: answers[row['correct_answer']],
            myAnswer: answers[row['my_answer']],
            theirAnswer: answers[row['their_answer']],
          ),
    ];
  }

  final int id;
  final QuestionKind kind;
  final List<QuestionAnswer> options;
  final int fixtureId;

  /// For the right answer.
  final double points;
  final QuestionStatus status;
  final QuestionAnswer? correctAnswer;
  final QuestionAnswer? myAnswer;

  /// In a challenge only. Null until the kickoff, and without an answer.
  final QuestionAnswer? theirAnswer;
}
