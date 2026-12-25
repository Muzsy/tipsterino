import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/coin_transaction.dart';

/// Reads the signed-in user's balance and movements. RLS limits both to the
/// user's own rows, and the client has no write access.
class WalletRepository {
  const WalletRepository(this._client);

  final SupabaseClient _client;

  /// A user without any movement has no row yet, which means zero.
  Future<int> fetchBalance() async {
    final row = await _client
        .from('user_stats')
        .select('tippcoins')
        .maybeSingle();
    return row?['tippcoins'] as int? ?? 0;
  }

  /// Newest first. [beforeId] continues after the last loaded row, so rows
  /// created in the meantime cannot shift the pages.
  Future<List<CoinTransaction>> fetchTransactions({
    required int limit,
    int? beforeId,
  }) async {
    var query = _client
        .from('coins_ledger')
        .select('id, type, amount, balance_after, note, reference_id, created_at');
    if (beforeId != null) {
      query = query.lt('id', beforeId);
    }
    final rows = await query.order('id', ascending: false).limit(limit);
    return rows.map(CoinTransaction.fromMap).toList();
  }
}
