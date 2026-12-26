import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import '../domain/invite.dart';

/// See docs/core_logic/invites.md.
abstract class InvitesRepository {
  /// The user's own code.
  Future<String> fetchCode();

  /// A new own code; the links with the earlier one stop working.
  Future<String> replaceCode();

  /// Who sent the invite, for guests too. Null for an unknown code.
  Future<FriendProfile?> fetchInviter(String code);

  /// Opens the invite as a member. Null when the answer is not understood.
  Future<RedeemResult?> redeem(String code);
}

class SupabaseInvitesRepository implements InvitesRepository {
  const SupabaseInvitesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> fetchCode() => _client.rpc<String>('get_invite_code');

  @override
  Future<String> replaceCode() => _client.rpc<String>('replace_invite_code');

  @override
  Future<FriendProfile?> fetchInviter(String code) async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'get_invite',
      params: {'p_code': code},
    );
    return row == null ? null : inviterFromMap(row);
  }

  @override
  Future<RedeemResult?> redeem(String code) async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      'redeem_invite',
      params: {'p_code': code},
    );
    return RedeemResult.parse(answer['status'] as String);
  }
}
