import 'package:tipsterino/src/features/membership/membership.dart';

class FakeMembershipRepository implements MembershipRepository {
  MembershipState? state = const MembershipState();

  /// What the state becomes once the server asked Stripe.
  MembershipState? stateAfterRefresh;
  Map<BillingMarket, List<MembershipPrice>> prices = {
    BillingMarket.hu: [
      (interval: BillingInterval.month, amount: 690, currency: 'HUF'),
      (interval: BillingInterval.year, amount: 5990, currency: 'HUF'),
    ],
    BillingMarket.abroad: [
      (interval: BillingInterval.month, amount: 2.49, currency: 'EUR'),
    ],
  };
  MembershipRefused? refusal;
  final payments = <(BillingMarket, BillingInterval)>[];
  int withdrawals = 0;

  @override
  Future<MembershipState?> fetch() async => state;

  @override
  Future<Map<BillingMarket, List<MembershipPrice>>> fetchPrices() async =>
      prices;

  @override
  Future<Uri> startPayment({
    required BillingMarket market,
    required BillingInterval interval,
    required String locale,
  }) async {
    if (refusal case final refusal?) throw refusal;
    payments.add((market, interval));
    return Uri.parse('https://stripe.test/pay');
  }

  @override
  Future<Uri> openManagement({required String locale}) async =>
      Uri.parse('https://stripe.test/manage');

  @override
  Future<void> refresh() async => state = stateAfterRefresh ?? state;

  @override
  Future<void> withdraw() async {
    withdrawals++;
    state = const MembershipState();
  }
}
