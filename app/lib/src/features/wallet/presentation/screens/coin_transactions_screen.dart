import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../application/wallet_providers.dart';
import '../../domain/coin_transaction.dart';

class CoinTransactionsScreen extends ConsumerStatefulWidget {
  const CoinTransactionsScreen({super.key});

  @override
  ConsumerState<CoinTransactionsScreen> createState() =>
      _CoinTransactionsScreenState();
}

class _CoinTransactionsScreenState
    extends ConsumerState<CoinTransactionsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(coinTransactionsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(coinTransactionsProvider);
    final notifier = ref.read(coinTransactionsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(loc.wallet_transactions_title)),
      body: RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: state.items.length + 1,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) => index < state.items.length
              ? _TransactionTile(state.items[index])
              : _buildFooter(loc, state, notifier),
        ),
      ),
    );
  }

  Widget _buildFooter(
    AppLocalizations loc,
    CoinTransactionsState state,
    CoinTransactionsNotifier notifier,
  ) {
    final Widget child;
    if (state.items.isNotEmpty && state.hasMore && !state.hasError) {
      // The footer is only built near the end of the list, so building it means
      // that the next page is needed. A running load ignores the call.
      Future.microtask(() {
        if (mounted) notifier.loadMore();
      });
      child = const CircularProgressIndicator();
    } else if (state.isLoading) {
      child = const CircularProgressIndicator();
    } else if (state.hasError) {
      child = Column(
        children: [
          Text(loc.wallet_transactions_error, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: notifier.loadMore,
            child: Text(loc.wallet_retry),
          ),
        ],
      );
    } else if (state.items.isEmpty) {
      child = Text(loc.wallet_transactions_empty, textAlign: TextAlign.center);
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: child),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile(this.transaction);

  final CoinTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    final theme = Theme.of(context);

    final createdAt = transaction.createdAt.toLocal();
    final date = material.formatShortDate(createdAt);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(createdAt),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final sign = transaction.amount < 0 ? '−' : '+';
    final note = transaction.note;
    final ticketId = transaction.ticketId;

    return ListTile(
      onTap: ticketId == null
          ? null
          : () => context.pushNamed(
              'ticket',
              pathParameters: {'ticketId': ticketId},
            ),
      title: Text(_title(loc)),
      subtitle: Text(
        ['$date $time', if (note != null && note.isNotEmpty) note].join('\n'),
      ),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$sign${material.formatDecimal(transaction.amount.abs())}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: transaction.amount < 0
                  ? theme.colorScheme.error
                  : AppSkin.of(context).palette.success,
            ),
          ),
          Text(
            loc.wallet_balance_after(
              material.formatDecimal(transaction.balanceAfter),
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  String _title(AppLocalizations loc) {
    return switch (transaction.type) {
      CoinTransactionType.openingBalance => loc.wallet_type_opening_balance,
      CoinTransactionType.signupBonus => loc.wallet_type_signup_bonus,
      CoinTransactionType.dailyBonus => loc.wallet_type_daily_bonus,
      CoinTransactionType.stake => loc.wallet_type_stake,
      CoinTransactionType.payout => loc.wallet_type_payout,
      CoinTransactionType.refund => loc.wallet_type_refund,
      CoinTransactionType.adjustment => loc.wallet_type_adjustment,
      CoinTransactionType.unknown => loc.wallet_type_unknown,
    };
  }
}
