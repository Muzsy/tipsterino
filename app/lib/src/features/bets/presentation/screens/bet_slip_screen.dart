import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import '../state/bet_slip_provider.dart';
import '../widgets/message_view.dart';
import '../widgets/bet_slip_form.dart';

/// The unsubmitted slip: picks, stake and submission.
class BetSlipScreen extends ConsumerWidget {
  const BetSlipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final slip = ref.watch(betSlipProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.bet_slip_title),
        actions: [
          if (slip.picks.isNotEmpty)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
              ),
              onPressed: slip.isLocked
                  ? null
                  : ref.read(betSlipProvider.notifier).clear,
              child: Text(loc.bet_slip_clear),
            ),
        ],
      ),
      body: slip.picks.isEmpty
          ? MessageView(
              scene: MessageScene.ticket,
              text: loc.bet_slip_empty,
              actionLabel: loc.bet_slip_to_matches,
              onAction: () => context.go('/matches'),
            )
          : BetSlipForm(slip),
    );
  }
}
