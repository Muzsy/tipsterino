import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../state/bet_slip_provider.dart';

/// Shows the number of picks and their total odds. Hidden while there is none.
class BetSlipBar extends ConsumerWidget {
  const BetSlipBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = ref.watch(betSlipProvider).values;
    if (picks.isEmpty) return const SizedBox.shrink();

    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final totalOdds = picks.fold(1.0, (total, pick) => total * pick.odds);
    final oddsFormat = NumberFormat('#,##0.00', loc.localeName);

    return Material(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                loc.bet_slip_summary(
                  picks.length,
                  oddsFormat.format(totalOdds),
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: ref.read(betSlipProvider.notifier).clear,
              child: Text(loc.bet_slip_clear),
            ),
          ],
        ),
      ),
    );
  }
}
