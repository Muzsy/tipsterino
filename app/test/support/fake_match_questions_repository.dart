import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';
import 'package:tipsterino/src/features/match_questions/data/match_questions_repository.dart';

/// A question of the answers of `get_challenge` and `get_team_match`.
Map<String, dynamic> testMatchQuestion(
  int id, {
  String kind = 'both_score',
  List<String> options = const ['yes', 'no'],
  int fixtureId = 1,
  String status = 'open',
  String? correct,
  String? mine,
  String? theirs,
}) => {
  'id': id,
  'kind': kind,
  'options': options,
  'fixture_id': fixtureId,
  'points': 1,
  'status': status,
  'correct_answer': correct,
  'my_answer': mine,
  'their_answer': theirs,
};

class FakeMatchQuestionsRepository implements MatchQuestionsRepository {
  final sent = <(int, QuestionAnswer)>[];
  bool isSaved = true;
  bool fails = false;

  /// Runs when an answer is saved.
  void Function()? onSaved;

  @override
  Future<bool> answer(int questionId, QuestionAnswer answer) async {
    sent.add((questionId, answer));
    if (fails) throw Exception('offline');
    if (isSaved) onSaved?.call();
    return isSaved;
  }
}
