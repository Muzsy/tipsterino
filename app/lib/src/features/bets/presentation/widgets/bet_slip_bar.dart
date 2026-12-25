import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../bet_labels.dart';
import '../state/bet_slip_provider.dart';

/// Shows the number of picks and their total odds, and opens the slip. Hidden
/// while there is no pick.
class BetSlipBar extends ConsumerWidget {
  const BetSlipBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slip = ref.watch(betSlipProvider);
    if (slip.picks.isEmpty) return const SizedBox.shrink();

    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    void open() => context.goNamed('betSlip');

    return Material(
      color: colors.primaryContainer,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  loc.bet_slip_summary(
                    slip.picks.length,
                    loc.odds(slip.totalOdds),
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
              FilledButton(onPressed: open, child: Text(loc.bet_slip_open)),
            ],
          ),
        ),
      ),
    );
  }
}
