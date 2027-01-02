import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/football_quiz.dart';

abstract class FootballQuizRepository {
  Future<FootballQuizRound?> start(String language);

  Future<FootballQuizAnswer> answer({
    required String roundId,
    required int position,
    required int choice,
    required String language,
  });

  Future<List<dynamic>> exportQuestions();

  Future<int> importQuestions(List<dynamic> questions);
}

/// The JSON import has a server-validated, one-based row number where available.
class FootballQuizImportException implements Exception {
  const FootballQuizImportException([this.row]);

  final int? row;
}

class SupabaseFootballQuizRepository implements FootballQuizRepository {
  const SupabaseFootballQuizRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<FootballQuizRound?> start(String language) async {
    final json = await _client.rpc<Map<String, dynamic>?>(
      'start_football_quiz',
      params: {'p_language': language},
    );
    return json == null ? null : FootballQuizRound.fromJson(json);
  }

  @override
  Future<FootballQuizAnswer> answer({
    required String roundId,
    required int position,
    required int choice,
    required String language,
  }) async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'answer_football_quiz',
      params: {
        'p_round': roundId,
        'p_position': position,
        'p_choice': choice,
        'p_language': language,
      },
    );
    return FootballQuizAnswer.fromJson(json);
  }

  @override
  Future<List<dynamic>> exportQuestions() =>
      _client.rpc<List<dynamic>>('admin_export_football_quiz');

  @override
  Future<int> importQuestions(List<dynamic> questions) async {
    try {
      return await _client.rpc<int>(
        'admin_import_football_quiz',
        params: {'p_questions': questions},
      );
    } on PostgrestException catch (error) {
      if (error.code == '22023') {
        throw FootballQuizImportException(
          int.tryParse(error.details?.toString() ?? ''),
        );
      }
      rethrow;
    }
  }
}
