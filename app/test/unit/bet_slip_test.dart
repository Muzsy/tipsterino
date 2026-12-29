import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/bets/bets.dart';
import 'package:tipsterino/src/features/bets/data/bet_slip_store.dart';
import 'package:tipsterino/src/features/bets/data/tickets_repository.dart';

import '../support/fake_tickets_repository.dart';

void main() {
  BetSlip slip(int stake, List<double> odds) => BetSlip(
    stake: stake,
    picks: {
      for (final (id, value) in odds.indexed) id: testPick(id, odds: value),
    },
  );

  group('payout', () {
    test('matches the worked example of the specification', () {
      expect(slip(100, [1.85, 2.10, 3.40]).payout(), 1320);
    });

    test('has no floating point loss', () {
      expect(slip(100, [1.15]).payout(), 115);
      expect(slip(10, [1.10, 1.10]).payout(), 12);
    });

    test('is capped, also when the product does not fit an int', () {
      expect(slip(100, [3, 3, 3]).payout(payoutMax: 1000), 1000);
      expect(
        slip(500, List.filled(12, 999999.99)).payout(payoutMax: 100000),
        100000,
      );
    });

    test('is unknown without a stake or a pick', () {
      expect(const BetSlip(stake: 10).payout(), isNull);
      expect(BetSlip(picks: {1: testPick(1)}).payout(), isNull);
    });
  });

  test('the lowest winning stake is the first one with a profit', () {
    for (final (odds, stake) in [
      ([1.08], 13),
      ([1.01], 100),
      ([1.03], 34),
      ([1.10], 10),
      ([2.0], 1),
      ([1.04, 1.03], 15),
    ]) {
      expect(slip(1, odds).minWinningStake, stake, reason: '$odds');
      expect(slip(stake, odds).payout(), stake + 1, reason: '$odds');
      expect(slip(stake - 1, odds).payout(), stake - 1, reason: '$odds');
    }
    expect(const BetSlip(stake: 10).minWinningStake, isNull);
  });

  test('request ids are version 4 UUIDs and differ', () {
    final ids = {for (var i = 0; i < 50; i++) newRequestId()};
    expect(ids, hasLength(50));
    expect(
      ids,
      everyElement(
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      ),
    );
  });

  test('only a rolled back call counts as a refusal', () {
    for (final code in ['22023', 'TC003', '42501', '57014', 'PGRST301']) {
      expect(isDatabaseRefusal(code), isTrue, reason: code);
    }
    for (final code in [null, '', '502', '504', '08006', '57P01']) {
      expect(isDatabaseRefusal(code), isFalse, reason: '$code');
    }
  });

  group('saved slip', () {
    late StateProvider<String?> userId;

    setUp(() => userId = StateProvider((_) => null));

    ProviderContainer open() {
      final container = ProviderContainer(
        overrides: [
          currentUserIdProvider.overrideWith((ref) => ref.watch(userId)),
        ],
      );
      addTearDown(container.dispose);
      container.listen(betSlipProvider, (_, _) {});
      return container;
    }

    BetSlipNotifier notifier(ProviderContainer container) =>
        container.read(betSlipProvider.notifier);

    test('survives a restart, and an early tap adds to it', () async {
      SharedPreferences.setMockInitialValues({});
      final first = open();
      await notifier(first).toggle(testPick(1, odds: 1.85));
      await notifier(first).setStake(50);
      await pumpEventQueue();

      final second = open();
      await notifier(second).toggle(testPick(2));
      final restored = second.read(betSlipProvider);
      expect(restored.picks.keys, [1, 2]);
      expect(restored.picks[1]!.odds, 1.85);
      expect(restored.picks[1]!.bettingClosesAt, DateTime.utc(2100));
      expect(restored.stake, 50);
    });

    test('is kept when signing in and deleted when signing out', () async {
      SharedPreferences.setMockInitialValues({});
      final container = open();
      await notifier(container).toggle(testPick(1));

      container.read(userId.notifier).state = 'user';
      await pumpEventQueue();
      expect(container.read(betSlipProvider).picks, isNotEmpty);

      container.read(userId.notifier).state = null;
      await pumpEventQueue();
      expect(container.read(betSlipProvider).picks, isEmpty);
      expect((await const BetSlipStore().load()).picks, isEmpty);
    });

    test('cannot change while a submission is unanswered', () async {
      SharedPreferences.setMockInitialValues({
        'bet_slip': jsonEncode(
          BetSlip(
            picks: {1: testPick(1)},
            stake: 10,
            pendingRequestId: 'pending',
          ).toJson(),
        ),
      });
      final container = open();
      final slipNotifier = notifier(container);

      expect(await slipNotifier.toggle(testPick(2)), BetSlipChange.locked);
      expect(await slipNotifier.remove(1), BetSlipChange.locked);
      await slipNotifier.setStake(20);
      final locked = await slipNotifier.lockForSubmission();
      expect(locked.pendingRequestId, 'pending');
      expect(locked.stake, 10);
      expect(locked.picks.keys, [1]);
    });

    test('unreadable data gives an empty slip', () async {
      SharedPreferences.setMockInitialValues({'bet_slip': '{"picks": 1}'});
      final container = open();
      await notifier(container).toggle(testPick(1));
      expect(container.read(betSlipProvider).picks.keys, [1]);
    });
  });
}
