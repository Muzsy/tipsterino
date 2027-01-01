import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/staff_status.dart';
import '../widgets/decisions_tab.dart';
import '../widgets/football_quiz_import_tab.dart';
import '../widgets/leagues_tab.dart';
import '../widgets/reports_tab.dart';
import '../widgets/server_settings_tab.dart';
import '../widgets/staff_gate.dart';
import '../widgets/users_tab.dart';
import '../widgets/visit_stats_tab.dart';

/// Reports, users, decisions, and for admins the settings of the server.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) => StaffGate(
    builder: (status) => _AdminTabs(
      // Another role has another number of tabs.
      key: ValueKey(status.isAdmin),
      status: status,
    ),
  );
}

class _AdminTabs extends StatelessWidget {
  const _AdminTabs({super.key, required this.status});

  final StaffStatus status;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isAdmin = status.isAdmin;
    return DefaultTabController(
      length: isAdmin ? 7 : 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(loc.admin_title),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              _CountTab(loc.admin_tab_reports, status.openReports),
              Tab(text: loc.admin_tab_users),
              _CountTab(loc.admin_tab_decisions, status.unsentEmails),
              if (isAdmin) ...[
                Tab(text: loc.admin_tab_settings),
                Tab(text: loc.admin_tab_leagues),
                Tab(text: loc.admin_tab_visits),
                Tab(text: loc.football_quiz_title),
              ],
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ReportsTab(isAdmin: isAdmin),
            UsersTab(isAdmin: isAdmin),
            const DecisionsTab(),
            if (isAdmin) ...const [
              ServerSettingsTab(),
              LeaguesTab(),
              VisitStatsTab(),
              FootballQuizImportTab(),
            ],
          ],
        ),
      ),
    );
  }
}

/// A tab with the number of things that wait there.
class _CountTab extends StatelessWidget {
  const _CountTab(this.label, this.count);

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Tab(
    child: Row(
      spacing: 8,
      children: [
        Text(label),
        if (count > 0) Badge.count(count: count),
      ],
    ),
  );
}
