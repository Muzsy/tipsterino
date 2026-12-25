import 'package:flutter/foundation.dart';

enum CoinTransactionType {
  openingBalance('opening_balance'),
  signupBonus('signup_bonus'),
  dailyBonus('daily_bonus'),
  stake('stake'),
  payout('payout'),
  refund('refund'),
  adjustment('adjustment'),

  /// A type added on the server after this app version was released.
  unknown('');

  const CoinTransactionType(this.code);

  final String code;

  static CoinTransactionType fromCode(String? code) {
    return values.firstWhere(
      (type) => type != unknown && type.code == code,
      orElse: () => unknown,
    );
  }
}

/// One row of the `coins_ledger` table.
@immutable
class CoinTransaction {
  const CoinTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.createdAt,
    this.note,
  });

  factory CoinTransaction.fromMap(Map<String, dynamic> map) {
    return CoinTransaction(
      id: map['id'] as int,
      type: CoinTransactionType.fromCode(map['type'] as String?),
      amount: map['amount'] as int,
      balanceAfter: map['balance_after'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      note: map['note'] as String?,
    );
  }

  final int id;
  final CoinTransactionType type;

  /// Signed: negative for a stake.
  final int amount;
  final int balanceAfter;
  final DateTime createdAt;

  /// Reason of a manual correction.
  final String? note;
}
