import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/daily_question/domain/daily_question.dart';

abstract class MatchQuestionsRepository {
  /// Gives or changes the answer. Returns whether it was saved: not after the
  /// first match closed.
  Future<bool> answer(int questionId, QuestionAnswer answer);
}

class SupabaseMatchQuestionsRepository implements MatchQuestionsRepository {
  const SupabaseMatchQuestionsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> answer(int questionId, QuestionAnswer answer) => _client
      .rpc<bool>(
        'answer_match_question',
        params: {'p_question_id': questionId, 'p_answer': answer.name},
      )
      .timeout(const Duration(seconds: 15));
}
