import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/ticket_rescue.dart';
import '../state/shop_providers.dart';
import 'duck_icon.dart';
import 'duck_splash.dart';

/// "VAR" on a lost ticket. Nothing when it cannot be asked for.
class TicketRescueCard extends ConsumerStatefulWidget {
  const TicketRescueCard(this.ticketId, {super.key});

  final String ticketId;

  @override
  ConsumerState<TicketRescueCard> createState() => _TicketRescueCardState();
}

class _TicketRescueCardState extends ConsumerState<TicketRescueCard> {
  bool _isSending = false;

  Future<void> _rescue(TicketRescue rescue) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          loc.rescue_question(
            loc.shop_points(rescue.price),
            loc.coins(rescue.payout),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.rescue_confirm),
          ),
        ],
      ),
    );
    if (isSure != true || !mounted) return;
    setState(() => _isSending = true);
    var isDone = false;
    try {
      isDone = await ref
          .read(shopRepositoryProvider)!
          .rescue(widget.ticketId, price: rescue.price);
    } catch (error) {
      debugPrint('The rescue failed: $error');
    }
    if (isDone && mounted) await showDuckSplash(context);
    if (!mounted) return;
    setState(() => _isSending = false);
    ref
      ..invalidate(ticketRescueProvider)
      ..invalidate(shopProvider)
      ..invalidate(walletBalanceProvider);
    if (isDone) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(loc.unknown_error_try_again)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final rescue = ref.watch(ticketRescueProvider(widget.ticketId)).valueOrNull;
    if (rescue == null) return const SizedBox.shrink();
    final TicketRescue(:status, :endsAt, :nextAt) = rescue;
    final missing = rescue.price - rescue.balance;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              loc.rescue_title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(switch (status) {
              TicketRescueStatus.waiting => loc.rescue_waiting,
              TicketRescueStatus.available => loc.rescue_available(
                loc.coins(rescue.payout),
              ),
              TicketRescueStatus.monthUsed =>
                nextAt == null
                    ? loc.rescue_month_used
                    : '${loc.rescue_month_used} ${loc.rescue_next(loc.fullDay(nextAt.toLocal()))}',
              TicketRescueStatus.used => loc.rescue_used(
                loc.coins(rescue.payout),
              ),
            }),
            if (status == TicketRescueStatus.available) ...[
              FilledButton.icon(
                onPressed: _isSending || missing > 0
                    ? null
                    : () => _rescue(rescue),
                icon: const DuckIcon(),
                label: Text(loc.rescue_button(loc.shop_points(rescue.price))),
              ),
              Text(
                [
                  if (missing > 0) loc.shop_missing(loc.shop_points(missing)),
                  if (endsAt != null) loc.rescue_until(loc.dateTime(endsAt)),
                ].join(' '),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
