import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/daily_question.dart';

/// The question was closed in the meantime.
class QuestionClosedException implements Exception {}

abstract class DailyQuestionRepository {
  /// Null while the feature is switched off.
  Future<DailyQuestionBoard?> fetch();

  /// Gives or changes the answer. Throws [QuestionClosedException] after the
  /// kickoff.
  Future<DailyQuestionBoard?> answer(int questionId, QuestionAnswer answer);
}

class SupabaseDailyQuestionRepository implements DailyQuestionRepository {
  const SupabaseDailyQuestionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<DailyQuestionBoard?> fetch() async =>
      _parse(await _client.rpc<Map<String, dynamic>?>('get_daily_question'));

  @override
  Future<DailyQuestionBoard?> answer(
    int questionId,
    QuestionAnswer answer,
  ) async {
    try {
      return _parse(
        await _client.rpc<Map<String, dynamic>?>(
          'answer_daily_question',
          params: {'p_question_id': questionId, 'p_answer': answer.name},
        ),
      );
    } on PostgrestException catch (error) {
      if (error.message == 'question_closed') throw QuestionClosedException();
      rethrow;
    }
  }

  static DailyQuestionBoard? _parse(Map<String, dynamic>? answer) =>
      answer == null ? null : DailyQuestionBoard.fromMap(answer);
}
