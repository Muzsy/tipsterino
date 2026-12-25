import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/user_profile.dart';

abstract class ProfileRepository {
  /// The profile of [userId], the own one for null. Null when it does not exist
  /// or one user blocked the other.
  Future<UserProfile?> fetch(String? userId);

  /// Hides the statistics from everyone but friends.
  Future<void> setPrivate({required bool isPrivate});

  Future<void> setAvatar(String avatarKey);
}

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserProfile?> fetch(String? userId) async {
    final map = await _client.rpc<Map<String, dynamic>?>(
      'get_profile',
      params: {'p_user_id': userId},
    );
    return map == null ? null : UserProfile.fromMap(map);
  }

  @override
  Future<void> setPrivate({required bool isPrivate}) => _client.rpc<void>(
    'set_private_profile',
    params: {'p_private': isPrivate},
  );

  @override
  Future<void> setAvatar(String avatarKey) => _client
      .from('profiles')
      .update({'avatar_key': avatarKey})
      .eq('id', _client.auth.currentUser!.id);
}
