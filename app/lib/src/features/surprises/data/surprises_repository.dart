import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/surprise.dart';

abstract class SurprisesRepository {
  /// Counts that the user has found [surprise], on any device. Returns how many
  /// times that has happened, 1 for the first one and 0 when they get none.
  Future<int> find(Surprise surprise);

  /// The line of [day] for the home page, null on most days.
  Future<String?> dayNote(DateTime day, String locale);
}

class SupabaseSurprisesRepository implements SurprisesRepository {
  const SupabaseSurprisesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<int> find(Surprise surprise) =>
      _client.rpc<int>('find_surprise', params: {'p_code': surprise.name});

  @override
  Future<String?> dayNote(DateTime day, String locale) => _client.rpc<String?>(
    'get_day_note',
    params: {
      'p_day': DateTime.utc(
        day.year,
        day.month,
        day.day,
      ).toIso8601String().substring(0, 10),
      'p_locale': locale,
    },
  );
}
