import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/bet_slip.dart';
import '../bet_labels.dart';
import 'label_value_row.dart';

/// Shows the old and new odds side by side. Returns true when the user accepts
/// the new ones.
Future<bool> showOddsChangeDialog(
  BuildContext context, {
  required BetSlip slip,
  required Map<int, double> newOdds,
  required int? payoutMax,
}) async {
  final newSlip = slip.withPicks({
    for (final MapEntry(key: id, value: pick) in slip.picks.entries)
      id: pick.withOdds(newOdds[id] ?? pick.odds),
  });
  final payout = newSlip.payout(payoutMax: payoutMax);

  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) {
      final loc = AppLocalizations.of(context)!;
      return AlertDialog(
        title: Text(loc.odds_change_title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final pick in slip.picks.values)
                if (newOdds[pick.fixtureId] case final odds?)
                  LabelValueRow(
                    '${pick.homeTeam} – ${pick.awayTeam}',
                    '${loc.odds(pick.odds)} → ${loc.odds(odds)}',
                  ),
              const Divider(),
              LabelValueRow(
                loc.bet_slip_total_odds,
                loc.odds(newSlip.totalOdds),
              ),
              if (payout != null)
                LabelValueRow(
                  loc.ticket_expected_payout,
                  loc.coins(payout),
                  isStrong: true,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.odds_change_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.odds_change_accept),
          ),
        ],
      );
    },
  );
  return accepted ?? false;
}
