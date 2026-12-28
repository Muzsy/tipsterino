import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import '../../domain/visit_stats.dart';
import '../state/admin_providers.dart';

/// How many players come back, and which games they use.
class VisitStatsTab extends ConsumerWidget {
  const VisitStatsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final isOff =
        ref.watch(appSettingsProvider).valueOrNull?['visit_stats_enabled'] == 0;
    return ref
        .watch(visitStatsProvider)
        .when(
          skipLoadingOnReload: true,
          data: (stats) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (isOff) Text(loc.admin_visits_off),
              Text(loc.admin_visits_active(stats.active)),
              const SizedBox(height: 16),
              SectionTitle(loc.admin_visits_games),
              for (final game in stats.games)
                ListTile(
                  dense: true,
                  title: Text(loc.admin_visits_game(game.code)),
                  trailing: Text('${game.players}'),
                ),
              const SizedBox(height: 16),
              SectionTitle(loc.admin_visits_returns),
              Text(loc.admin_visits_returns_info),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _ReturnsTable(stats.weeks),
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => MessageView(
            text: loc.unknown_error_try_again,
            actionLabel: loc.common_retry,
            onAction: () => ref.invalidate(visitStatsProvider),
          ),
        );
  }
}

class _ReturnsTable extends StatelessWidget {
  const _ReturnsTable(this.weeks);

  final List<RegistrationWeek> weeks;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final date = DateFormat.MMMd(loc.localeName);
    final percent = NumberFormat.percentPattern(loc.localeName);
    String share(double? value) => value == null ? '–' : percent.format(value);
    return DataTable(
      columnSpacing: 20,
      columns: [
        DataColumn(label: Text(loc.admin_visits_week)),
        for (final label in [
          loc.admin_visits_registered,
          loc.admin_visits_next_day,
          loc.admin_visits_week_after,
          loc.admin_visits_month,
        ])
          DataColumn(label: Text(label), numeric: true),
      ],
      rows: [
        for (final week in weeks)
          DataRow(
            cells: [
              DataCell(Text(date.format(week.week))),
              DataCell(Text('${week.registered}')),
              DataCell(Text(share(week.nextDay))),
              DataCell(Text(share(week.weekAfter))),
              DataCell(Text(share(week.month))),
            ],
          ),
      ],
    );
  }
}
