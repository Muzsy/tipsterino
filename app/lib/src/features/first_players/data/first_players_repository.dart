import 'package:supabase_flutter/supabase_flutter.dart';

/// The shirt and the badge of the first players. See
/// docs/core_logic/first_players.md.
abstract class FirstPlayersRepository {
  /// Whether it waits for the user in the ice. Null when they have not got it.
  /// Also gives it to them when it is due.
  Future<bool?> fetchMine();

  /// The user has broken the ice. Puts the shirt on with [isWorn].
  Future<void> open({required bool isWorn});

  /// Whether the badge is on the profile of [userId].
  Future<bool> hasBadge(String userId);
}

class SupabaseFirstPlayersRepository implements FirstPlayersRepository {
  const SupabaseFirstPlayersRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<bool?> fetchMine() async {
    final map = await _client
        .rpc<Map<String, dynamic>?>('get_my_first_player')
        .timeout(_timeout);
    return map?['is_new'] as bool?;
  }

  @override
  Future<void> open({required bool isWorn}) => _client
      .rpc<void>('open_first_player', params: {'p_wear': isWorn})
      .timeout(_timeout);

  @override
  Future<bool> hasBadge(String userId) => _client
      .rpc<bool>('is_first_player', params: {'p_user_id': userId})
      .timeout(_timeout);
}
