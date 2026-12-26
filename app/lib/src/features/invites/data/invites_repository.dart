import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/invite.dart';

/// See docs/core_logic/invites.md.
abstract class InvitesRepository {
  /// The user's own code.
  Future<String> fetchCode();

  /// A new own code; the links with the earlier one stop working.
  Future<String> replaceCode();

  /// What the invite is, for guests too. Null for an unknown code.
  Future<Invite?> fetchInvite(String code);

  /// Opens the invite of a friend as a member. Null when the answer is not understood.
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
  Future<Invite?> fetchInvite(String code) async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'get_invite',
      params: {'p_code': code},
    );
    return row == null ? null : Invite.fromMap(row);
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
