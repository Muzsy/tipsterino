class FootballQuizQuestion {
  const FootballQuizQuestion({required this.prompt, required this.options});

  factory FootballQuizQuestion.fromJson(Map<String, dynamic> json) =>
      FootballQuizQuestion(
        prompt: json['prompt'] as String,
        options: List<String>.from(json['options'] as List),
      );

  final String prompt;
  final List<String> options;
}

class FootballQuizRound {
  const FootballQuizRound({
    required this.id,
    required this.questions,
    required this.answered,
    required this.score,
  });

  factory FootballQuizRound.fromJson(Map<String, dynamic> json) =>
      FootballQuizRound(
        id: json['id'] as String,
        questions: [
          for (final item in json['questions'] as List)
            FootballQuizQuestion.fromJson(item as Map<String, dynamic>),
        ],
        answered: json['answered'] as int,
        score: json['score'] as int,
      );

  final String id;
  final List<FootballQuizQuestion> questions;
  final int answered;
  final int score;
}

class FootballQuizAnswer {
  const FootballQuizAnswer({
    required this.choice,
    required this.correct,
    required this.explanation,
    required this.score,
  });

  factory FootballQuizAnswer.fromJson(Map<String, dynamic> json) =>
      FootballQuizAnswer(
        choice: json['choice'] as int,
        correct: json['correct'] as int,
        explanation: json['explanation'] as String,
        score: json['score'] as int,
      );

  final int choice;
  final int correct;
  final String explanation;
  final int score;

  bool get isCorrect => choice == correct;
}
