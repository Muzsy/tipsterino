import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/result_colors.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/user_profile.dart';

/// Betting statistics of a profile in pictures, or why there are none.
class StatsCard extends StatelessWidget {
  const StatsCard({super.key, required this.profile});

  final UserProfile profile;

  /// From this width all pictures are beside each other.
  static const _wideFrom = 600.0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final stats = profile.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(loc.profile_stats),
        if (stats == null || stats.settled == 0)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                stats == null
                    ? loc.profile_stats_private
                    : profile.relation == ProfileRelation.self
                    ? loc.profile_stats_empty
                    : loc.profile_stats_empty_other,
              ),
            ),
          )
        else ...[
          _WonAndLost(stats),
          _pictures(context, loc, stats),
        ],
      ],
    );
  }

  Widget _pictures(
    BuildContext context,
    AppLocalizations loc,
    TicketStats stats,
  ) {
    final style = AppSkin.of(context).style;
    final hitRate = stats.hitRate;
    Widget tile(SceneColors colors, String art, String value, String label) =>
        SceneTile(
          colors: colors,
          art: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SvgPicture.asset('assets/$art.svg', height: 72),
          ),
          title: value,
          subtitle: label,
          onTap: null,
        );
    final tiles = [
      if (hitRate != null)
        tile(
          style.friendScene,
          'reactions/target',
          NumberFormat.percentPattern(loc.localeName).format(hitRate),
          loc.profile_stat_hit_rate,
        ),
      tile(
        style.machineScene,
        'reactions/fire',
        loc.number(stats.streak),
        loc.profile_stat_streak,
      ),
      tile(
        style.friendScene,
        'play/growth',
        '${stats.net > 0 ? '+' : ''}${loc.coins(stats.net)}',
        loc.profile_stat_net,
      ),
      tile(
        style.cupScene,
        'trophies/classic',
        loc.coins(stats.biggestWin),
        loc.profile_stat_biggest_win,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => CardGrid(
        columns: constraints.maxWidth >= _wideFrom ? tiles.length : 2,
        fillsLastRow: true,
        children: tiles,
      ),
    );
  }
}

/// The won tickets against the lost ones.
class _WonAndLost extends StatelessWidget {
  const _WonAndLost(this.stats);

  final TicketStats stats;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    Widget count(int value, String label, CrossAxisAlignment alignment) =>
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: alignment,
              children: [
                Text(loc.number(value), style: textTheme.titleLarge),
                Text(
                  label,
                  textAlign: switch (alignment) {
                    CrossAxisAlignment.start => TextAlign.start,
                    CrossAxisAlignment.end => TextAlign.end,
                    _ => TextAlign.center,
                  },
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          spacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                count(
                  stats.won,
                  loc.profile_stat_won,
                  CrossAxisAlignment.start,
                ),
                count(
                  stats.settled,
                  loc.profile_stat_settled,
                  CrossAxisAlignment.center,
                ),
                count(
                  stats.lost,
                  loc.profile_stat_lost,
                  CrossAxisAlignment.end,
                ),
              ],
            ),
            if (stats.won + stats.lost > 0)
              ClipRRect(
                borderRadius: skin.controlRadius,
                child: SizedBox(
                  height: 28,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (count, color) in [
                        (stats.won, ResultColors.won),
                        (stats.lost, ResultColors.lost),
                      ])
                        if (count > 0)
                          Expanded(
                            flex: count,
                            child: ColoredBox(color: color),
                          ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
