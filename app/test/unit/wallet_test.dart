import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/rewards/application/daily_bonus_claim_provider.dart';
import 'package:tipsterino/src/features/rewards/data/daily_bonus_rpc.dart';
import 'package:tipsterino/src/features/rewards/domain/daily_bonus_grant_result.dart';
import 'package:tipsterino/src/features/wallet/application/wallet_providers.dart';
import 'package:tipsterino/src/features/wallet/domain/coin_transaction.dart';

import '../support/fake_wallet_repository.dart';

void main() {
  group('CoinTransaction', () {
    Map<String, dynamic> row(String type) => {
      'id': 7,
      'type': type,
      'amount': -100,
      'balance_after': 450,
      'note': null,
      'created_at': '2026-12-25T12:00:00+00:00',
    };

    test('parses a ledger row', () {
      final transaction = CoinTransaction.fromMap(row('stake'));

      expect(transaction.type, CoinTransactionType.stake);
      expect(transaction.amount, -100);
      expect(transaction.balanceAfter, 450);
      expect(transaction.createdAt, DateTime.utc(2026, 12, 25, 12));
    });

    test('accepts a type this app version does not know', () {
      expect(
        CoinTransaction.fromMap(row('gift')).type,
        CoinTransactionType.unknown,
      );
    });
  });

  test('AppSettings has no value for a missing key', () {
    final settings = AppSettings.fromJson({'stake_max': 500});

    expect(settings['stake_max'], 500);
    expect(settings['stake_min'], isNull);
    expect(settings.dailyBonusAmount, isNull);
  });

  group('CoinTransactionsNotifier', () {
    test('loads page by page and stops at the end', () async {
      final notifier = CoinTransactionsNotifier(FakeWalletRepository(count: 45));

      await notifier.refresh();
      expect(notifier.state.items, hasLength(20));
      await notifier.loadMore();
      await notifier.loadMore();

      expect(
        notifier.state.items.map((item) => item.id),
        List.generate(45, (index) => 45 - index),
      );
      expect(notifier.state.hasMore, isFalse);
    });

    test('keeps the loaded rows after an error and can retry', () async {
      final repository = FakeWalletRepository(count: 30);
      final notifier = CoinTransactionsNotifier(repository);
      await notifier.refresh();

      repository.fails = true;
      await notifier.loadMore();
      expect(notifier.state.hasError, isTrue);
      expect(notifier.state.items, hasLength(20));

      repository.fails = false;
      await notifier.loadMore();
      expect(notifier.state.hasError, isFalse);
      expect(notifier.state.items, hasLength(30));
    });

    test('refresh replaces the list', () async {
      final repository = FakeWalletRepository(count: 30);
      final notifier = CoinTransactionsNotifier(repository);
      await notifier.refresh();
      await notifier.loadMore();

      repository.count = 31;
      await notifier.refresh();

      expect(notifier.state.items, hasLength(20));
      expect(notifier.state.items.first.id, 31);
    });
  });

  test('every granted daily bonus reloads the balance', () async {
    final repository = FakeWalletRepository(balance: 500);
    var granted = true;
    final container = ProviderContainer(
      overrides: [
        walletRepositoryProvider.overrideWithValue(repository),
        dailyBonusRpcCallerProvider.overrideWithValue(
          () async => DailyBonusGrantResult(
            granted: granted,
            amount: 50,
            reason: granted
                ? DailyBonusReason.granted
                : DailyBonusReason.alreadyClaimedToday,
          ),
        ),
        dailyBonusStatusLoaderProvider.overrideWithValue(() async => null),
      ],
    );
    addTearDown(container.dispose);
    container.listen(walletBalanceProvider, (_, _) {});
    final claim = container.read(dailyBonusClaimProvider.notifier);

    expect(await container.read(walletBalanceProvider.future), 500);
    for (final balance in [550, 600]) {
      repository.balance = balance;
      await claim.claim();
      expect(await container.read(walletBalanceProvider.future), balance);
    }
    granted = false;
    await claim.claim();
    await container.read(walletBalanceProvider.future);
    expect(repository.balanceCalls, 4, reason: 'the refusal clears the result');
  });

  group('daily bonus status at start', () {
    final next = DateTime.now().toUtc().add(const Duration(hours: 3));

    DailyBonusClaimNotifier createNotifier() => DailyBonusClaimNotifier(
      () async => DailyBonusGrantResult(
        granted: true,
        amount: 50,
        reason: DailyBonusReason.granted,
        nextEligibleAt: next,
      ),
    );

    test('a bonus claimed earlier today shows as claimed', () async {
      final notifier = createNotifier();
      await notifier.loadStatus(() async => next);
      expect(notifier.state.isClaimedNow, isTrue);
      expect(notifier.state.cachedNextEligibleAt, next);
    });

    test('an available bonus and a failed check leave it claimable', () async {
      final notifier = createNotifier();
      await notifier.loadStatus(() async => null);
      await notifier.loadStatus(() async => throw StateError('offline'));
      expect(notifier.state.isClaimedNow, isFalse);
      expect(notifier.state.lastError, isNull);
    });

    test('a slow check does not overwrite the answer of a claim', () async {
      final notifier = createNotifier();
      final slow = Completer<DateTime?>();
      final check = notifier.loadStatus(() => slow.future);
      await notifier.claim();
      slow.complete(next);
      await check;
      expect(notifier.state.lastResult!.granted, isTrue);
    });
  });
}
