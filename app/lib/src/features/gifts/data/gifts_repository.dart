import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/gift.dart';

abstract class GiftsRepository {
  /// Also takes the gift of this month. Null while the feature is off.
  Future<MyGifts?> fetchMine();

  /// Puts [gift] on, or only takes note of it, which takes a celebration off.
  Future<void> use(Gift gift, {required bool isUsed});

  /// The months behind the badge of a member, null without a badge.
  Future<int?> fetchClubMonths(String userId);

  Future<void> hideBadge({required bool isHidden});
}

class SupabaseGiftsRepository implements GiftsRepository {
  const SupabaseGiftsRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<MyGifts?> fetchMine() async {
    final map = await _client
        .rpc<Map<String, dynamic>?>('get_my_gifts')
        .timeout(_timeout);
    return map == null ? null : MyGifts.fromMap(map);
  }

  @override
  Future<void> use(Gift gift, {required bool isUsed}) => _client
      .rpc<void>('use_gift', params: {'p_code': gift.code, 'p_use': isUsed})
      .timeout(_timeout);

  @override
  Future<int?> fetchClubMonths(String userId) => _client
      .rpc<int?>('get_club_badge', params: {'p_user_id': userId})
      .timeout(_timeout);

  @override
  Future<void> hideBadge({required bool isHidden}) => _client
      .rpc<void>('set_club_badge_hidden', params: {'p_hidden': isHidden})
      .timeout(_timeout);
}
