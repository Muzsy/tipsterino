import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/football_quiz.dart';

abstract class FootballQuizRepository {
  Future<FootballQuizOptions> options();

  Future<List<FootballQuizGame>> games();

  Future<({String? id, String? reason})> challenge(
    String requestId,
    List<String> friends,
  );

  Future<({String? id, String? reason})> startMachine(String requestId);

  Future<FootballQuizGame?> play({
    required String gameId,
    required String language,
    String action = 'read',
    int? position,
    int? choice,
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
  Future<FootballQuizOptions> options() async => FootballQuizOptions.fromJson(
    await _client.rpc<Map<String, dynamic>>(
      'get_football_quiz_challenge_options',
    ),
  );

  @override
  Future<List<FootballQuizGame>> games() async => [
    for (final game in await _client.rpc<List<dynamic>>(
      'get_football_quiz_challenges',
    ))
      FootballQuizGame.fromJson(game as Map<String, dynamic>),
  ];

  @override
  Future<({String? id, String? reason})> challenge(
    String requestId,
    List<String> friends,
  ) async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'start_football_quiz_challenge',
      params: {'p_request_id': requestId, 'p_friends': friends},
    );
    return (id: json['id'] as String?, reason: json['reason'] as String?);
  }

  @override
  Future<({String? id, String? reason})> startMachine(String requestId) async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'start_football_quiz_machine',
      params: {'p_request_id': requestId},
    );
    return (id: json['id'] as String?, reason: json['reason'] as String?);
  }

  @override
  Future<FootballQuizGame?> play({
    required String gameId,
    required String language,
    String action = 'read',
    int? position,
    int? choice,
  }) async {
    final json = await _client.rpc<Map<String, dynamic>?>(
      'play_football_quiz_challenge',
      params: {
        'p_game': gameId,
        'p_language': language,
        'p_action': action,
        'p_position': position,
        'p_choice': choice,
      },
    );
    return json == null ? null : FootballQuizGame.fromJson(json);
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
