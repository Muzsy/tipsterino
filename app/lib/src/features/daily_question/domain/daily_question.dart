import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// What is asked. The server sends only the code.
enum QuestionKind {
  firstHalfGoal('first_half_goal'),
  bothScore('both_score'),
  threeGoals('three_goals'),
  moreShotsOn('more_shots_on'),
  moreCorners('more_corners'),
  tenCorners('ten_corners');

  const QuestionKind(this.code);

  final String code;

  /// Null for a kind that this version cannot ask yet.
  static QuestionKind? tryParse(Object? code) =>
      values.where((kind) => kind.code == code).firstOrNull;
}

/// The names are what the server sends.
enum QuestionAnswer { yes, no, home, draw, away }

/// The names are what the server sends. Void: the match gave no answer.
enum QuestionStatus {
  open,
  settled,
  voided;

  static QuestionStatus fromCode(String code) => switch (code) {
    'settled' => settled,
    'void' => voided,
    _ => open,
  };
}

class DailyQuestion {
  const DailyQuestion({
    required this.id,
    required this.kind,
    required this.options,
    required this.homeTeam,
    required this.awayTeam,
    required this.closesAt,
    required this.status,
    required this.correctAnswer,
    required this.myAnswer,
  });

  /// Null for a kind that this version cannot ask yet.
  static DailyQuestion? fromMap(Map<String, dynamic> map) {
    final kind = QuestionKind.tryParse(map['kind']);
    if (kind == null) return null;
    final answers = QuestionAnswer.values.asNameMap();
    return DailyQuestion(
      id: map['id'] as int,
      kind: kind,
      options: [
        for (final option in map['options'] as List<dynamic>)
          answers[option as String]!,
      ],
      homeTeam: map['home_team'] as String,
      awayTeam: map['away_team'] as String,
      closesAt: DateTime.parse(map['closes_at'] as String),
      status: QuestionStatus.fromCode(map['status'] as String),
      correctAnswer: answers[map['correct_answer']],
      myAnswer: answers[map['my_answer']],
    );
  }

  final int id;
  final QuestionKind kind;
  final List<QuestionAnswer> options;
  final String homeTeam;
  final String awayTeam;
  final DateTime closesAt;
  final QuestionStatus status;
  final QuestionAnswer? correctAnswer;
  final QuestionAnswer? myAnswer;

  bool isOpenAt(DateTime now) =>
      status == QuestionStatus.open && now.isBefore(closesAt);

  bool isWaitingAt(DateTime now) => isOpenAt(now) && myAnswer == null;
}

/// Answer of the `get_daily_question` database function. See
/// docs/core_logic/daily_question.md.
class DailyQuestionBoard {
  const DailyQuestionBoard({
    required this.xp,
    required this.streak,
    required this.question,
    required this.previous,
    required this.friends,
  });

  factory DailyQuestionBoard.fromMap(Map<String, dynamic> map) {
    DailyQuestion? question(String key) => switch (map[key]) {
      final Map<String, dynamic> row => DailyQuestion.fromMap(row),
      _ => null,
    };
    return DailyQuestionBoard(
      xp: map['xp'] as int,
      streak: map['streak'] as int,
      question: question('question'),
      previous: question('previous'),
      friends: [
        for (final row
            in (map['friends'] as List<dynamic>).cast<Map<String, dynamic>>())
          (profile: FriendProfile.fromMap(row), streak: row['streak'] as int),
      ],
    );
  }

  /// For a right answer.
  final int xp;

  /// Right answers in a row; a day without an answer does not end it.
  final int streak;

  /// Null on a day without a match.
  final DailyQuestion? question;

  /// The last one the user answered before today.
  final DailyQuestion? previous;

  /// Friends with a streak, the longest first.
  final List<({FriendProfile profile, int streak})> friends;

  bool get isEmpty => question == null && previous == null;
}
