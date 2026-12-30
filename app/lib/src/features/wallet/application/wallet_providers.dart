import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/keep_between_pages.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/rewards/rewards.dart';

import '../data/wallet_repository.dart';
import '../domain/coin_transaction.dart';

/// Null when Supabase is not configured or nobody is signed in. Rebuilt for
/// every user, so nothing of the previous user stays in memory.
final walletRepositoryProvider = Provider<WalletRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) {
    return null;
  }
  return WalletRepository(client);
});

final walletBalanceProvider = FutureProvider.autoDispose<int?>((ref) async {
  ref.keepBetweenPages();
  // Every granted bonus is a new result object, so each one reloads the balance.
  ref.watch(
    postAuthInitProvider.select((state) {
      final result = state.lastResult;
      return result != null && result.granted ? result : null;
    }),
  );
  ref.watch(
    dailyBonusClaimProvider.select((state) {
      final result = state.lastResult;
      return result != null && result.granted ? result : null;
    }),
  );
  return ref.watch(walletRepositoryProvider)?.fetchBalance();
});

class CoinTransactionsState {
  const CoinTransactionsState({
    this.items = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.hasError = false,
  });

  final List<CoinTransaction> items;
  final bool isLoading;
  final bool hasMore;
  final bool hasError;
}

class CoinTransactionsNotifier extends StateNotifier<CoinTransactionsState> {
  CoinTransactionsNotifier(this._repository)
    : super(const CoinTransactionsState());

  static const pageSize = 20;

  final WalletRepository? _repository;

  /// Loads the first page and replaces the list.
  Future<void> refresh() => _load(replace: true);

  /// Loads the next page. Also used to retry after an error.
  Future<void> loadMore() async {
    if (state.hasMore) {
      await _load(replace: false);
    }
  }

  Future<void> _load({required bool replace}) async {
    final repository = _repository;
    if (repository == null || state.isLoading) {
      return;
    }

    final previous = state;
    state = CoinTransactionsState(
      items: previous.items,
      hasMore: previous.hasMore,
      isLoading: true,
    );

    try {
      final page = await repository.fetchTransactions(
        limit: pageSize,
        beforeId: replace ? null : previous.items.lastOrNull?.id,
      );
      if (!mounted) return;
      state = CoinTransactionsState(
        items: replace ? page : [...previous.items, ...page],
        hasMore: page.length == pageSize,
      );
    } catch (_) {
      if (!mounted) return;
      state = CoinTransactionsState(
        items: previous.items,
        hasMore: previous.hasMore,
        hasError: true,
      );
    }
  }
}

final coinTransactionsProvider =
    StateNotifierProvider.autoDispose<
      CoinTransactionsNotifier,
      CoinTransactionsState
    >((ref) => CoinTransactionsNotifier(ref.watch(walletRepositoryProvider)));
