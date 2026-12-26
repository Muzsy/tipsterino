import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/coin_icon.dart';

import '../../application/wallet_providers.dart';

/// Shows the TippCoin balance and opens the list of movements.
class BalanceCard extends ConsumerWidget {
  const BalanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final numbers = MaterialLocalizations.of(context);
    final balance = ref.watch(walletBalanceProvider);

    if (balance.hasError && !balance.isLoading) {
      return Card(
        child: ListTile(
          leading: const CoinIcon(size: 36),
          title: Text(loc.wallet_balance_error),
          trailing: TextButton(
            onPressed: () => ref.invalidate(walletBalanceProvider),
            child: Text(loc.wallet_retry),
          ),
        ),
      );
    }

    final value = balance.valueOrNull;
    if (value == null && !balance.isLoading) {
      return const SizedBox.shrink();
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const CoinIcon(size: 36),
        title: Text(loc.wallet_balance_label),
        subtitle: Text(
          value == null ? '…' : loc.wallet_amount(numbers.formatDecimal(value)),
          style: textTheme.titleLarge,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.pushNamed('transactions'),
      ),
    );
  }
}
