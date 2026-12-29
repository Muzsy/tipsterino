/// How often a membership is paid.
enum BillingInterval { month, year }

/// Where the buyer pays from. Abroad Stripe itself is the seller.
enum BillingMarket { hu, abroad }

/// The membership of the signed-in user.
class Membership {
  const Membership({
    required this.interval,
    this.isPaymentFailing = false,
    this.renewsAt,
    this.endsAt,
    this.withdrawUntil,
  });

  Membership.fromMap(Map<String, dynamic> map)
    : interval = BillingInterval.values.byName(map['interval'] as String),
      isPaymentFailing = map['status'] == 'past_due',
      renewsAt = _time(map['renews_at']),
      endsAt = _time(map['ends_at']),
      withdrawUntil = _time(map['withdraw_until']);

  static DateTime? _time(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();

  final BillingInterval interval;

  /// The renewal could not be charged, and it is tried again.
  final bool isPaymentFailing;

  /// Null once it was cancelled.
  final DateTime? renewsAt;

  /// Null while it renews itself.
  final DateTime? endsAt;

  /// Until then it can be given back for the whole price. Null after that.
  final DateTime? withdrawUntil;
}

/// What the user can do about the membership.
class MembershipState {
  const MembershipState({this.membership, this.canBuyAbroad = false});

  MembershipState.fromMap(Map<String, dynamic> map)
    : canBuyAbroad = map['can_buy_abroad'] as bool,
      membership = switch (map['membership']) {
        final Map<String, dynamic> membership => Membership.fromMap(membership),
        _ => null,
      };

  /// Null for who has none.
  final Membership? membership;
  final bool canBuyAbroad;
}

typedef MembershipPrice = ({
  BillingInterval interval,
  num amount,
  String currency,
});

/// The server said no, for a reason the app has words for.
class MembershipRefused implements Exception {
  const MembershipRefused(this.reason);

  final String reason;
}
