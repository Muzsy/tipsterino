import 'package:flutter/foundation.dart';

enum CoinTransactionType {
  openingBalance('opening_balance'),
  signupBonus('signup_bonus'),
  dailyBonus('daily_bonus'),
  stake('stake'),
  payout('payout'),
  refund('refund'),

  /// "VAR" on a lost ticket.
  rescue('rescue'),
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
    this.referenceId,
  });

  factory CoinTransaction.fromMap(Map<String, dynamic> map) {
    return CoinTransaction(
      id: map['id'] as int,
      type: CoinTransactionType.fromCode(map['type'] as String?),
      amount: map['amount'] as int,
      balanceAfter: map['balance_after'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
      note: map['note'] as String?,
      referenceId: map['reference_id'] as String?,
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

  /// What the movement belongs to; its meaning depends on the type.
  final String? referenceId;

  /// The ticket behind a stake, a payout, a refund or a rescue.
  String? get ticketId => switch (type) {
    CoinTransactionType.stake ||
    CoinTransactionType.payout ||
    CoinTransactionType.refund ||
    CoinTransactionType.rescue => referenceId,
    _ => null,
  };
}
