import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/shirt.dart';

/// The shirts that the users designed.
abstract class ShirtsRepository {
  /// By user id. Those are missing who have no shirt.
  Future<Map<String, Shirt>> fetchShirts(List<String> userIds);

  /// Null while the feature is off on the server.
  Future<MyShirt?> fetchMine();

  /// False when the user may not design a shirt.
  Future<bool> save(Shirt shirt);

  Future<void> remove();

  /// The most users in one [fetchShirts].
  static const maxUsers = 200;
}

class SupabaseShirtsRepository implements ShirtsRepository {
  const SupabaseShirtsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, Shirt>> fetchShirts(List<String> userIds) async {
    final map = await _client.rpc<Map<String, dynamic>>(
      'get_shirts',
      params: {'p_user_ids': userIds},
    );
    return {
      for (final MapEntry(:key, :value) in map.entries)
        key: ?Shirt.tryParse(value as Map<String, dynamic>),
    };
  }

  @override
  Future<MyShirt?> fetchMine() async {
    final map = await _client.rpc<Map<String, dynamic>?>('get_my_shirt');
    if (map == null) return null;
    final shirt = map['shirt'] as Map<String, dynamic>?;
    return (
      shirt: shirt == null ? null : Shirt.tryParse(shirt),
      canDesign: map['can_design'] as bool,
    );
  }

  @override
  Future<bool> save(Shirt shirt) async {
    final answer = await _client.rpc<String>(
      'save_shirt',
      params: {
        'p_pattern': shirt.pattern.name,
        'p_main': shirt.main.name,
        'p_second': shirt.second.name,
        'p_sleeves': shirt.sleeves.name,
        'p_number': shirt.number,
      },
    );
    return answer == 'saved';
  }

  @override
  Future<void> remove() => _client.rpc<void>('remove_shirt');
}
