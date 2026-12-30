import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/hat.dart';

abstract class HatsRepository {
  /// By user id. Those are missing who wear no hat.
  Future<Map<String, Hat>> fetchHats(List<String> userIds);

  /// Null while the shop is off on the server.
  Future<MyHats?> fetchMine();

  /// Puts on one that the user has, or takes it off with null.
  Future<void> wear(Hat? hat);

  /// The most users in one [fetchHats].
  static const maxUsers = 200;
}

class SupabaseHatsRepository implements HatsRepository {
  const SupabaseHatsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, Hat>> fetchHats(List<String> userIds) async {
    final map = await _client.rpc<Map<String, dynamic>>(
      'get_hats',
      params: {'p_user_ids': userIds},
    );
    return {
      for (final MapEntry(:key, :value) in map.entries)
        key: ?Hat.tryParse(value),
    };
  }

  @override
  Future<MyHats?> fetchMine() async {
    final map = await _client.rpc<Map<String, dynamic>?>('get_my_hats');
    if (map == null) return null;
    return (
      owned: [
        for (final code in map['owned'] as List<dynamic>) ?Hat.tryParse(code),
      ],
      worn: Hat.tryParse(map['worn']),
    );
  }

  @override
  Future<void> wear(Hat? hat) => _client.rpc<void>(
    'use_shop_item',
    params: {'p_kind': 'hat', 'p_code': hat?.code},
  );
}
