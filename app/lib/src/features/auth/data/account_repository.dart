import 'package:supabase_flutter/supabase_flutter.dart';

enum DeleteAccountResult { deleted, wrongPassword, tooManyAttempts }

abstract class AccountRepository {
  /// Deletes the signed-in user's account and all their data for good.
  Future<DeleteAccountResult> deleteAccount(String password);
}

class SupabaseAccountRepository implements AccountRepository {
  const SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<DeleteAccountResult> deleteAccount(String password) async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      'delete_own_account',
      params: {'p_password': password},
    );
    if (answer['deleted'] == true) return DeleteAccountResult.deleted;
    return switch (answer['reason']) {
      'wrong_password' => DeleteAccountResult.wrongPassword,
      'rate_limited' => DeleteAccountResult.tooManyAttempts,
      final reason => throw StateError('Unknown refusal: $reason'),
    };
  }
}
