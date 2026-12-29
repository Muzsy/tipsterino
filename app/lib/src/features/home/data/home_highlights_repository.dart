import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/home_highlight.dart';

abstract class HomeHighlightsRepository {
  /// What is most interesting about the signed-in user now. Empty while the
  /// feature is switched off.
  Future<List<HomeHighlight>> fetch();
}

class SupabaseHomeHighlightsRepository implements HomeHighlightsRepository {
  const SupabaseHomeHighlightsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<HomeHighlight>> fetch() async => HomeHighlight.listFrom(
    await _client.rpc<List<dynamic>>('get_home_highlights'),
  );
}
