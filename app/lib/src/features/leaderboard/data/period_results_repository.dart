import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/period_result.dart';

abstract class PeriodResultsRepository {
  /// The latest results the user has not closed yet.
  Future<List<PeriodResult>> fetchResults();

  /// The user has seen the result.
  Future<void> hide(int id);

  /// Null when the user may not see them. The own ones for null.
  Future<List<Medal>?> fetchMedals(String? userId);

  /// Places by user id of the first three of the last month.
  Future<Map<String, int>> fetchMonthWinners();
}

class SupabasePeriodResultsRepository implements PeriodResultsRepository {
  const SupabasePeriodResultsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PeriodResult>> fetchResults() async => [
    for (final row in await _client.rpc<List<dynamic>>('get_period_results'))
      ?PeriodResult.tryParse(row as Map<String, dynamic>),
  ];

  @override
  Future<void> hide(int id) =>
      _client.rpc<void>('hide_period_result', params: {'p_id': id});

  @override
  Future<List<Medal>?> fetchMedals(String? userId) async {
    final rows = await _client.rpc<List<dynamic>?>(
      'get_medals',
      params: {'p_user_id': userId},
    );
    if (rows == null) return null;
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        (
          isMonth: row['period'] == 'month',
          place: row['place'] as int,
          count: row['count'] as int,
        ),
    ];
  }

  @override
  Future<Map<String, int>> fetchMonthWinners() async => {
    for (final row in (await _client.rpc<List<dynamic>>(
      'get_month_winners',
    )).cast<Map<String, dynamic>>())
      row['user_id'] as String: row['place'] as int,
  };
}
