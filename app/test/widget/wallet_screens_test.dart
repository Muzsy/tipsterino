import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/wallet/application/wallet_providers.dart';
import 'package:tipsterino/src/features/wallet/domain/coin_transaction.dart';
import 'package:tipsterino/src/features/wallet/presentation/screens/coin_transactions_screen.dart';

import '../support/fake_wallet_repository.dart';

void main() {
  Future<void> pumpHome(
    WidgetTester tester,
    FakeWalletRepository repository,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          walletRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  CoinTransaction row(
    int id,
    CoinTransactionType type,
    int amount,
    int balanceAfter, {
    String? note,
  }) => CoinTransaction(
    id: id,
    type: type,
    amount: amount,
    balanceAfter: balanceAfter,
    createdAt: DateTime.utc(2026, 12, id),
    note: note,
  );

  testWidgets('the balance on the home screen opens the transactions', (
    tester,
  ) async {
    await pumpHome(
      tester,
      FakeWalletRepository(
        balance: 1415,
        rows: [
          row(3, CoinTransactionType.adjustment, 1000, 1415, note: 'Lost bet'),
          row(2, CoinTransactionType.stake, -85, 415),
          row(1, CoinTransactionType.signupBonus, 500, 500),
        ],
      ),
    );

    await tester.tap(find.text('1,415 TippCoins'));
    await tester.pumpAndSettle();

    expect(find.byType(CoinTransactionsScreen), findsOneWidget);
    expect(find.text('+1,000'), findsOneWidget);
    expect(find.textContaining('Lost bet'), findsOneWidget);
    expect(find.text('−85'), findsOneWidget);
    expect(find.text('Balance: 415'), findsOneWidget);
    expect(find.text('Signup bonus'), findsOneWidget);
  });

  testWidgets('a balance that failed to load can be retried', (tester) async {
    final repository = FakeWalletRepository(balance: 500)..fails = true;
    await pumpHome(tester, repository);
    expect(find.text('Could not load your balance.'), findsOneWidget);

    repository.fails = false;
    await tester.tap(find.text('Retry').first);
    await tester.pumpAndSettle();
    expect(find.text('500 TippCoins'), findsOneWidget);
  });

  testWidgets('transactions: error, retry, empty state', (tester) async {
    final repository = FakeWalletRepository();
    await pumpHome(tester, repository);
    repository.fails = true;
    await tester.tap(find.text('0 TippCoins'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your transactions.'), findsOneWidget);

    repository.fails = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No transactions yet.'), findsOneWidget);
  });

  testWidgets('transactions: scrolling loads the older ones', (tester) async {
    await pumpHome(tester, FakeWalletRepository(balance: 2250, count: 45));
    await tester.tap(find.text('2,250 TippCoins'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Balance: 50'),
      500,
      scrollable: find.descendant(
        of: find.byType(CoinTransactionsScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Balance: 50'), findsOneWidget);
  });
}
