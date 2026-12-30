import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_labels.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../domain/content_report.dart';
import '../domain/staff_decision.dart';

extension AdminLabels on AppLocalizations {
  String reportTarget(ReportTarget target) => switch (target) {
    ReportTarget.message => admin_target_message,
    ReportTarget.profile => admin_target_profile,
    ReportTarget.teamMessage => admin_target_team_message,
    ReportTarget.team => admin_target_team,
  };

  /// "Spam: the note (reporter)"
  String reportEntry(ReportEntry entry) => [
    [reportReason(entry.reason), ?entry.note].join(': '),
    if (entry.reporter case final reporter?) '($reporter)',
  ].join(' ');

  String refusal(StaffRefusal refusal) => switch (refusal) {
    StaffRefusal.protected => admin_refusal_protected,
    StaffRefusal.alreadyResolved => admin_refusal_already_resolved,
    StaffRefusal.contentGone => admin_refusal_content_gone,
    StaffRefusal.invalidName => admin_refusal_invalid_name,
    StaffRefusal.nameTaken => admin_refusal_name_taken,
    StaffRefusal.noTeam => admin_refusal_no_team,
    StaffRefusal.insufficientBalance => admin_refusal_insufficient_balance,
    StaffRefusal.wrongName => admin_refusal_wrong_name,
    StaffRefusal.outOfRange => admin_refusal_out_of_range,
    StaffRefusal.conflict => admin_refusal_conflict,
  };

  /// What was done, one entry for each measure.
  List<String> decisionActions(StaffDecision decision) => [
    for (final action in decision.actions)
      switch (action) {
        StaffAction.warn => admin_done_warn,
        StaffAction.removeContent => admin_done_remove_content,
        StaffAction.renameUser => admin_done_rename_user(
          decision.oldName ?? '',
          decision.newName ?? '',
        ),
        StaffAction.renameTeam => admin_done_rename_team(
          decision.oldName ?? '',
          decision.newName ?? '',
        ),
        StaffAction.suspend => switch (decision.suspendedUntil) {
          final until? => admin_done_suspend_until(dateTime(until)),
          null => admin_done_suspend,
        },
        StaffAction.liftSuspension => admin_done_lift_suspension,
        StaffAction.adjustBalance => admin_done_adjust_balance(
          signedCoins(decision.amount ?? 0),
        ),
        StaffAction.adjustPoints => admin_done_adjust_balance(
          _signed(decision.amount ?? 0, shop_points),
        ),
      },
  ];

  String signedCoins(int amount) => _signed(amount, coins);

  String _signed(int amount, String Function(int) label) =>
      '${amount > 0 ? '+' : ''}${label(amount)}';

  /// Text of the email that the terms promise: the decision, the reason, and how
  /// to object.
  String decisionEmail(StaffDecision decision) => [
    admin_email_greeting(decision.newName ?? decision.user.nickname),
    admin_email_decision,
    [for (final action in decisionActions(decision)) '- $action'].join('\n'),
    admin_email_reason(decision.reason),
    if (decision.content case final content?) admin_email_content(content),
    admin_email_appeal,
    'Tipsterino',
  ].join('\n\n');
}
