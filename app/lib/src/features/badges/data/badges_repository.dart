import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/badge.dart';

abstract class BadgesRepository {
  /// All badges of the signed-in user for a null [userId], else the earned ones
  /// of that user. Null when switched off or hidden by the owner.
  Future<List<UserBadge>?> fetch(String? userId);
}

class SupabaseBadgesRepository implements BadgesRepository {
  const SupabaseBadgesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<UserBadge>?> fetch(String? userId) async {
    final rows = await _client.rpc<List<dynamic>?>(
      'get_badges',
      params: {'p_user_id': userId},
    );
    return rows == null ? null : UserBadge.listFrom(rows);
  }
}
