@Tags(['live-supabase'])
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/wallet/data/wallet_repository.dart';
import 'package:tipsterino/src/features/wallet/domain/coin_transaction.dart';

import '../support/live_supabase.dart';

void main() {
  final suffix = Random().nextInt(1 << 32).toRadixString(36);
  late LiveUser user;
  late LiveUser other;

  setUpAll(() async {
    user = await LiveUser.register('wallet_a_$suffix');
    other = await LiveUser.register('wallet_b_$suffix');
  });
  tearDownAll(() async {
    await user.client.dispose();
    await other.client.dispose();
  });

  test('a guest can read the settings', () async {
    final guest = createLiveSupabaseClient();
    addTearDown(guest.dispose);

    final settings = AppSettings.fromJson(
      await guest.rpc<Map<String, dynamic>>('get_app_settings'),
    );

    expect(settings['stake_min'], 10);
    expect(settings['stake_max'], 500);
    expect(settings['payout_max'], 100000);
    expect(settings.dailyBonusAmount, 50);
  });

  test('bonuses build a balance that equals the movements', () async {
    final wallet = WalletRepository(user.client);
    expect(await wallet.fetchBalance(), 0);
    expect(await wallet.fetchTransactions(limit: 20), isEmpty);

    await user.client.rpc<dynamic>('grant_signup_bonus_if_eligible');
    final answers = await Future.wait([
      for (var i = 0; i < 10; i++)
        user.client.rpc<Map<String, dynamic>>('grant_daily_bonus_if_eligible'),
    ]);

    final reasons = answers.map((answer) => answer['reason']).toList()..sort();
    expect(reasons, [
      ...List.filled(9, 'already_claimed_today'),
      'granted',
    ]);

    final transactions = await wallet.fetchTransactions(limit: 20);
    expect(transactions.map((t) => (t.type, t.amount, t.balanceAfter)), [
      (CoinTransactionType.dailyBonus, 50, 550),
      (CoinTransactionType.signupBonus, 500, 500),
    ]);
    expect(await wallet.fetchBalance(), 550);
    expect(
      await wallet.fetchTransactions(limit: 20, beforeId: transactions[0].id),
      hasLength(1),
    );
  });

  test('another user cannot read the movements', () async {
    final rows = await other.client
        .from('coins_ledger')
        .select()
        .eq('user_id', user.id);
    expect(rows, isEmpty);
  });

  test('direct writes are refused', () async {
    final denied = throwsA(
      isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
    );
    final client = user.client;

    await expectLater(
      client
          .from('user_stats')
          .update({'tippcoins': 9999})
          .eq('user_id', user.id),
      denied,
    );
    await expectLater(
      client.from('coins_ledger').insert({
        'user_id': user.id,
        'type': 'payout',
        'amount': 9999,
        'balance_after': 9999,
        'reference_id': 'forged',
      }),
      denied,
    );
    await expectLater(
      client.rpc<dynamic>(
        'post_coin_transaction',
        params: {
          'p_user_id': user.id,
          'p_type': 'payout',
          'p_amount': 9999,
          'p_reference_id': 'forged',
        },
      ),
      denied,
    );
    await expectLater(
      client.from('app_settings').update({'value': 1}).eq('key', 'stake_min'),
      denied,
    );
  });
}
