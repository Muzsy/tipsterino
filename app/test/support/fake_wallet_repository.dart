import 'package:tipsterino/src/features/wallet/data/wallet_repository.dart';
import 'package:tipsterino/src/features/wallet/domain/coin_transaction.dart';

/// Holds [count] daily bonuses of 50 with ids from 1, or the given [rows].
class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository({this.balance = 0, this.count = 0, this.rows});

  int balance;
  int count;
  List<CoinTransaction>? rows;
  bool fails = false;
  int balanceCalls = 0;

  @override
  Future<int> fetchBalance() async {
    balanceCalls++;
    if (fails) throw StateError('offline');
    return balance;
  }

  @override
  Future<List<CoinTransaction>> fetchTransactions({
    required int limit,
    int? beforeId,
  }) async {
    if (fails) throw StateError('offline');
    final all =
        rows ??
        [
          for (var id = count; id > 0; id--)
            CoinTransaction(
              id: id,
              type: CoinTransactionType.dailyBonus,
              amount: 50,
              balanceAfter: id * 50,
              createdAt: DateTime.utc(2026).add(Duration(days: id)),
            ),
        ];
    return all
        .where((row) => beforeId == null || row.id < beforeId)
        .take(limit)
        .toList();
  }
}
