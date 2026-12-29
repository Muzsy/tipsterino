import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/membership.dart';

abstract class MembershipRepository {
  /// Null while the feature is off for the user.
  Future<MembershipState?> fetch();

  /// The present prices. One that is not sold is missing.
  Future<Map<BillingMarket, List<MembershipPrice>>> fetchPrices();

  /// The page of Stripe where the membership is paid. Call it only after the user
  /// agreed to the terms.
  Future<Uri> startPayment({
    required BillingMarket market,
    required BillingInterval interval,
    required String locale,
  });

  /// The page of Stripe where the card is changed and the membership cancelled.
  Future<Uri> openManagement({required String locale});

  /// Makes the server ask Stripe about the payment now.
  Future<void> refresh();

  /// Gives the membership back within 14 days: it ends, the money goes back.
  Future<void> withdraw();
}

class SupabaseMembershipRepository implements MembershipRepository {
  const SupabaseMembershipRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  /// These wait for Stripe too.
  static const _paymentTimeout = Duration(seconds: 45);

  final SupabaseClient _client;

  Future<Map<String, dynamic>> _call(
    String action, [
    Map<String, dynamic> params = const {},
  ]) async {
    try {
      final answer = await _client.functions
          .invoke('billing', body: {'action': action, ...params})
          .timeout(_paymentTimeout);
      return answer.data as Map<String, dynamic>;
    } on FunctionException catch (error) {
      if (error case FunctionException(
        status: 409,
        details: {'error': final String reason},
      )) {
        throw MembershipRefused(reason);
      }
      rethrow;
    }
  }

  @override
  Future<MembershipState?> fetch() async {
    final map = await _client
        .rpc<Map<String, dynamic>?>('get_membership')
        .timeout(_timeout);
    return map == null ? null : MembershipState.fromMap(map);
  }

  @override
  Future<Map<BillingMarket, List<MembershipPrice>>> fetchPrices() async {
    final map = await _call('prices');
    return {
      for (final market in BillingMarket.values)
        market: [
          for (final price in map[market.name] as List<dynamic>)
            (
              interval: BillingInterval.values.byName(
                (price as Map<String, dynamic>)['interval'] as String,
              ),
              amount: price['amount'] as num,
              currency: price['currency'] as String,
            ),
        ],
    };
  }

  @override
  Future<Uri> startPayment({
    required BillingMarket market,
    required BillingInterval interval,
    required String locale,
  }) async {
    final answer = await _call('pay', {
      'market': market.name,
      'interval': interval.name,
      'locale': locale,
      'consent': true,
    });
    return Uri.parse(answer['url'] as String);
  }

  @override
  Future<Uri> openManagement({required String locale}) async {
    final answer = await _call('manage', {'locale': locale});
    return Uri.parse(answer['url'] as String);
  }

  @override
  Future<void> refresh() => _call('refresh');

  @override
  Future<void> withdraw() => _call('withdraw');
}
