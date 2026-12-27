import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../../domain/content_report.dart';
import '../admin_labels.dart';
import '../state/admin_providers.dart';
import 'decision_dialog.dart';
import 'staff_list.dart';
import 'staff_form_dialog.dart';

class ReportsTab extends ConsumerStatefulWidget {
  const ReportsTab({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  ConsumerState<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends ConsumerState<ReportsTab> {
  bool _isOpen = true;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(loc.admin_reports_open)),
              ButtonSegment(
                value: false,
                label: Text(loc.admin_reports_closed),
              ),
            ],
            selected: {_isOpen},
            onSelectionChanged: (values) =>
                setState(() => _isOpen = values.single),
          ),
        ),
        Expanded(
          child: StaffList(
            items: ref.watch(reportsProvider(_isOpen)),
            emptyText: _isOpen
                ? loc.admin_reports_none
                : loc.admin_reports_none_closed,
            onRefresh: () => refreshStaffLists(ref),
            itemBuilder: (report) =>
                _ReportCard(report, isAdmin: widget.isAdmin),
          ),
        ),
      ],
    );
  }
}

class _ReportCard extends ConsumerStatefulWidget {
  const _ReportCard(this.report, {required this.isAdmin});

  final ContentReport report;
  final bool isAdmin;

  @override
  ConsumerState<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends ConsumerState<_ReportCard> {
  bool _isDismissing = false;

  Future<void> _dismiss() async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isDismissing = true);
    String message;
    try {
      final refusal = await ref
          .read(adminRepositoryProvider)!
          .dismissReport(widget.report.id);
      message = refusal == null
          ? loc.admin_report_dismissed
          : loc.refusal(refusal);
    } catch (_) {
      message = loc.unknown_error_try_again;
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (!mounted) return;
    setState(() => _isDismissing = false);
    refreshStaffLists(ref);
  }

  Future<void> _decide() async {
    final report = widget.report;
    final isDone = await openStaffForm(
      context,
      DecisionDialog(
        user: report.user,
        isAdmin: widget.isAdmin,
        report: report,
      ),
      doneMessage: AppLocalizations.of(context)!.admin_decision_done,
    );
    if (isDone && mounted) refreshStaffLists(ref);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final report = widget.report;
    final resolvedAt = report.resolvedAt;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              '${loc.reportTarget(report.target)} · ${loc.dateTime(report.createdAt)}',
              style: textTheme.bodySmall,
            ),
            SelectableText(report.content, style: textTheme.titleMedium),
            for (final entry in report.entries) Text(loc.reportEntry(entry)),
            if (report.earlierDecisions > 0)
              Text(
                loc.admin_earlier_decisions(report.earlierDecisions),
                style: textTheme.titleSmall,
              ),
            if (resolvedAt != null)
              Text(
                [
                  report.isDismissed
                      ? loc.admin_resolution_dismissed
                      : loc.admin_resolution_actioned,
                  loc.dateTime(resolvedAt),
                  ?report.resolvedBy,
                ].join(' · '),
                style: textTheme.bodySmall,
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (resolvedAt == null) ...[
                  if (report.canAct)
                    FilledButton(
                      onPressed: _isDismissing ? null : _decide,
                      child: Text(loc.admin_decide),
                    ),
                  OutlinedButton(
                    onPressed: _isDismissing ? null : _dismiss,
                    child: Text(loc.admin_dismiss),
                  ),
                ],
                TextButton(
                  onPressed: () => context.pushNamed(
                    'adminUser',
                    pathParameters: {'userId': report.user.id},
                  ),
                  child: Text(loc.admin_reported_user(report.user.nickname)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
