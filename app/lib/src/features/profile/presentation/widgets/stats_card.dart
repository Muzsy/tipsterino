import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/label_value_row.dart';

import '../../domain/user_profile.dart';

/// Betting statistics of a profile, or why there are none.
class StatsCard extends StatelessWidget {
  const StatsCard({super.key, required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final stats = profile.stats;
    final hitRate = stats?.hitRate;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.profile_stats,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (stats == null)
              Text(loc.profile_stats_private)
            else if (stats.settled == 0)
              Text(
                profile.relation == ProfileRelation.self
                    ? loc.profile_stats_empty
                    : loc.profile_stats_empty_other,
              )
            else ...[
              LabelValueRow(
                loc.profile_stat_settled,
                loc.number(stats.settled),
              ),
              LabelValueRow(loc.profile_stat_won, loc.number(stats.won)),
              LabelValueRow(loc.profile_stat_lost, loc.number(stats.lost)),
              if (hitRate != null)
                LabelValueRow(
                  loc.profile_stat_hit_rate,
                  NumberFormat.percentPattern(loc.localeName).format(hitRate),
                ),
              LabelValueRow(
                loc.profile_stat_net,
                '${stats.net > 0 ? '+' : ''}${loc.coins(stats.net)}',
              ),
              LabelValueRow(
                loc.profile_stat_biggest_win,
                loc.coins(stats.biggestWin),
              ),
              LabelValueRow(loc.profile_stat_streak, loc.number(stats.streak)),
            ],
          ],
        ),
      ),
    );
  }
}
