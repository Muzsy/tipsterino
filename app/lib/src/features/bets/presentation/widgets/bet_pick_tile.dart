import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../../domain/bet_pick.dart';
import '../../domain/submit_result.dart';
import '../bet_labels.dart';

/// One pick on the slip, with what blocks it.
class BetPickTile extends StatelessWidget {
  const BetPickTile({
    super.key,
    required this.pick,
    required this.problem,
    required this.onRemove,
  });

  final BetPick pick;
  final TipProblem? problem;

  /// Null while the slip cannot be edited.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final problemText = switch (problem) {
      null => null,
      TipClosed() => loc.bet_slip_tip_closed,
      OddsStale() => loc.bet_slip_tip_stale,
      OddsChanged(:final newOdds) => loc.bet_slip_tip_changed(
        loc.odds(pick.odds),
        loc.odds(newOdds),
      ),
    };

    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: TeamPairPicture(
        homeTeam: pick.homeTeam,
        awayTeam: pick.awayTeam,
      ),
      title: Text('${pick.homeTeam} – ${pick.awayTeam}'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(loc.dateTime(pick.kickoffAt)),
          Text(loc.bet_pick_choice(loc.outcome(pick.outcome))),
          if (problemText != null)
            Text(problemText, style: TextStyle(color: theme.colorScheme.error)),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(loc.odds(pick.odds), style: theme.textTheme.titleMedium),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: loc.bet_slip_remove,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
