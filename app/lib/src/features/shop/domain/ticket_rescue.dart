/// The names are what the server sends.
enum TicketRescueStatus {
  /// One tip is lost, the others are not all decided yet.
  waiting('waiting'),
  available('available'),

  /// The user has already rescued as many this month as possible.
  monthUsed('month_used'),
  used('used');

  const TicketRescueStatus(this.code);

  final String code;
}

/// A lost ticket that points of the shop can pay back a part of, called "VAR".
/// See docs/core_logic/shop.md.
class TicketRescue {
  const TicketRescue({
    required this.status,
    required this.payout,
    required this.price,
    required this.balance,
    required this.endsAt,
    required this.nextAt,
  });

  /// Null for a state that only a newer version of the app knows.
  static TicketRescue? tryParse(Map<String, dynamic> map) {
    final status = TicketRescueStatus.values
        .where((status) => status.code == map['status'])
        .firstOrNull;
    if (status == null) return null;
    return TicketRescue(
      status: status,
      payout: map['payout'] as int? ?? 0,
      price: map['price'] as int? ?? 0,
      balance: map['balance'] as int? ?? 0,
      endsAt: DateTime.tryParse(map['ends_at'] as String? ?? ''),
      nextAt: DateTime.tryParse(map['next_at'] as String? ?? ''),
    );
  }

  final TicketRescueStatus status;

  /// TippCoin it gives or gave, 0 while waiting.
  final int payout;

  /// In points, like [balance].
  final int price;
  final int balance;

  /// It can be asked for until then.
  final DateTime? endsAt;

  /// When the next one can be asked for, if not now.
  final DateTime? nextAt;
}
