import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/tip_hint.dart';

abstract class TipHintsRepository {
  /// By the id of the match. Matches without a known fact are not in it.
  Future<Map<int, TipHint>> fetch();
}

class SupabaseTipHintsRepository implements TipHintsRepository {
  const SupabaseTipHintsRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<Map<int, TipHint>> fetch() async {
    final rows = await _client
        .rpc<List<dynamic>?>('get_tip_hints')
        .timeout(_timeout);
    final hints = [
      for (final row in rows ?? const [])
        TipHint.fromMap(row as Map<String, dynamic>),
    ];
    return {for (final hint in hints) hint.fixtureId: hint};
  }
}
