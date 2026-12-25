import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';

import '../../domain/bet_slip.dart';
import '../../domain/submit_result.dart';
import '../bet_labels.dart';
import '../state/bet_slip_provider.dart';
import '../state/ticket_submission_provider.dart';
import '../widgets/bet_pick_tile.dart';
import '../widgets/label_value_row.dart';
import '../widgets/message_view.dart';
import '../widgets/odds_change_dialog.dart';
import '../widgets/stake_field.dart';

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
              onPressed: slip.isLocked
                  ? null
                  : ref.read(betSlipProvider.notifier).clear,
              child: Text(loc.bet_slip_clear),
            ),
        ],
      ),
      body: slip.picks.isEmpty
          ? MessageView(
              text: loc.bet_slip_empty,
              actionLabel: loc.bet_slip_to_matches,
              onAction: () => context.go('/matches'),
            )
          : _SlipForm(slip),
    );
  }
}

class _SlipForm extends ConsumerWidget {
  const _SlipForm(this.slip);

  final BetSlip slip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    final isSignedIn = ref.watch(currentUserIdProvider) != null;
    final balance = isSignedIn
        ? ref.watch(walletBalanceProvider).valueOrNull
        : null;
    final submission = ref.watch(ticketSubmissionProvider);
    final notifier = ref.read(betSlipProvider.notifier);

    final problems = {
      for (final pick in slip.picks.values)
        pick.fixtureId: pick.isClosedAt(now)
            ? const TipClosed()
            : submission.problemOf(slip, pick.fixtureId),
    };
    final hasClosedTip = problems.values.any((problem) => problem is TipClosed);
    final stakeMin = settings?['stake_min'];
    final stakeMax = settings?['stake_max'];
    final maxTips = settings?['ticket_max_tips'];
    final hasTooManyTips = maxTips != null && slip.picks.length > maxTips;

    final refusal = submission.refusalOf(slip);
    final stake = slip.stake;
    final stakeError = _stakeError(
      loc,
      stake: stake,
      min: stakeMin,
      max: stakeMax,
      balance: balance,
      refusal: refusal,
    );
    final payout = slip.payout(payoutMax: settings?['payout_max']);

    // An unanswered request may be repeated whatever the slip looks like now.
    final canSubmit =
        !submission.isBusy &&
        (slip.isLocked ||
            stake != null &&
                stake > 0 &&
                stakeError == null &&
                !hasClosedTip &&
                !hasTooManyTips);

    final notice = switch (submission.phase) {
      SubmissionPhase.checking => loc.bet_slip_checking,
      SubmissionPhase.sending => null,
      SubmissionPhase.idle when slip.isLocked => loc.bet_slip_unconfirmed,
      SubmissionPhase.idle when hasClosedTip => loc.bet_slip_closed_notice,
      SubmissionPhase.idle when hasTooManyTips => loc.bet_slip_full(maxTips),
      SubmissionPhase.idle => switch (refusal) {
        TooManyTips(:final limit) => loc.bet_slip_full(limit),
        SubmitFailed() => loc.bet_slip_failed,
        TipsUnavailable(:final problems)
            when problems.values.any((problem) => problem is OddsStale) =>
          loc.bet_slip_stale_notice,
        _ => null,
      },
    };

    final list = ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        for (final pick in slip.picks.values)
          BetPickTile(
            key: ValueKey(pick.fixtureId),
            pick: pick,
            problem: problems[pick.fixtureId],
            onRemove: slip.isLocked
                ? null
                : () => notifier.remove(pick.fixtureId),
          ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: StakeField(
            stake: stake,
            onChanged: notifier.setStake,
            isEnabled: !slip.isLocked,
            balance: balance,
            min: stakeMin,
            max: stakeMax,
            errorText: stakeError,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            loc.matches_market_note,
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );

    // Stays on screen however long the slip is.
    final summary = Material(
      color: theme.colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabelValueRow(loc.bet_slip_total_odds, loc.odds(slip.totalOdds)),
            LabelValueRow(
              loc.ticket_expected_payout,
              payout == null ? '–' : loc.coins(payout),
              isStrong: true,
            ),
            if (notice != null) ...[
              const SizedBox(height: 4),
              Text(
                notice,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: submission.isBusy ? null : theme.colorScheme.error,
                ),
              ),
            ],
            if (!isSignedIn) ...[
              const SizedBox(height: 4),
              Text(loc.bet_slip_login_notice, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 4),
            if (isSignedIn)
              FilledButton(
                onPressed: canSubmit ? () => _submit(context, ref) : null,
                child: submission.isBusy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        slip.isLocked
                            ? loc.bet_slip_check_again
                            : loc.bet_slip_submit,
                      ),
              )
            else
              FilledButton(
                onPressed: () => context.goNamed(
                  'login',
                  queryParameters: {'from': '/matches/slip'},
                ),
                child: Text(loc.logInButton),
              ),
          ],
        ),
      ),
    );

    return Column(
      children: [
        Expanded(child: list),
        summary,
      ],
    );
  }

  /// Submits, and submits again as long as the user accepts changed odds.
  Future<void> _submit(BuildContext context, WidgetRef ref) async {
    while (true) {
      final ticketId = await ref
          .read(ticketSubmissionProvider.notifier)
          .submit();
      if (!context.mounted) return;
      if (ticketId != null) {
        context.goNamed('ticket', pathParameters: {'ticketId': ticketId});
        return;
      }

      final slip = ref.read(betSlipProvider);
      final refusal = ref.read(ticketSubmissionProvider).refusalOf(slip);
      if (refusal is! TipsUnavailable || !refusal.isOnlyOddsChange) return;

      final newOdds = {
        for (final MapEntry(:key, :value) in refusal.problems.entries)
          if (value is OddsChanged) key: value.newOdds,
      };
      final accepted = await showOddsChangeDialog(
        context,
        slip: slip,
        newOdds: newOdds,
        payoutMax: ref.read(appSettingsProvider).valueOrNull?['payout_max'],
      );
      if (!accepted || !context.mounted) return;
      await ref.read(betSlipProvider.notifier).acceptOdds(newOdds);
      if (!context.mounted) return;
    }
  }
}

String? _stakeError(
  AppLocalizations loc, {
  required int? stake,
  required int? min,
  required int? max,
  required int? balance,
  required SubmitRefused? refusal,
}) {
  if (stake == null) return null;
  if (refusal is StakeOutOfRange) {
    return loc.bet_slip_stake_range(
      loc.number(refusal.min),
      loc.number(refusal.max),
    );
  }
  if (refusal is InsufficientBalance) {
    return loc.bet_slip_low_balance(loc.coins(refusal.balance));
  }
  if (min != null && max != null && (stake < min || stake > max)) {
    return loc.bet_slip_stake_range(loc.number(min), loc.number(max));
  }
  if (balance != null && stake > balance) {
    return loc.bet_slip_low_balance(loc.coins(balance));
  }
  return null;
}
