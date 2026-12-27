import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';

import '../../domain/content_report.dart';
import '../../domain/staff_decision.dart';
import '../state/admin_providers.dart';
import 'staff_form_dialog.dart';

enum _Sanction { none, warn, suspend }

/// The measures against a user, about a report or without one.
class DecisionDialog extends ConsumerStatefulWidget {
  const DecisionDialog({
    super.key,
    required this.user,
    required this.isAdmin,
    this.report,
    this.isCaptain = false,
  });

  final FriendProfile user;

  /// Only an admin can suspend without an end.
  final bool isAdmin;
  final ContentReport? report;

  /// Whether the user answers for the name of a team.
  final bool isCaptain;

  @override
  ConsumerState<DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends ConsumerState<DecisionDialog> {
  static const _dayOptions = [1, 7, 30];

  final _name = TextEditingController();
  final _reason = TextEditingController();
  late bool _removes = widget.report?.canRemove ?? false;

  /// Which name is replaced, if any.
  StaffAction? _rename;
  _Sanction _sanction = _Sanction.none;
  int? _days = 7;

  @override
  void dispose() {
    _name.dispose();
    _reason.dispose();
    super.dispose();
  }

  Set<StaffAction> get _actions => {
    if (_removes) StaffAction.removeContent,
    ?_rename,
    ...switch (_sanction) {
      _Sanction.none => const {},
      _Sanction.warn => const {StaffAction.warn},
      _Sanction.suspend => const {StaffAction.suspend},
    },
  };

  String? _validate() {
    final loc = AppLocalizations.of(context)!;
    if (_actions.isEmpty) return loc.admin_decision_none;
    if (_rename != null && _name.text.trim().isEmpty) {
      return loc.admin_decision_name_missing;
    }
    if (_reason.text.trim().isEmpty) return loc.admin_reason_missing;
    return null;
  }

  Future<StaffRefusal?> _submit() => ref
      .read(adminRepositoryProvider)!
      .decide(
        DecisionRequest(
          userId: widget.user.id,
          actions: _actions,
          reason: _reason.text.trim(),
          reportId: widget.report?.id,
          days: _sanction == _Sanction.suspend ? _days : null,
          name: _rename == null ? null : _name.text.trim(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final report = widget.report;
    final canRenameUser =
        report == null || report.target == ReportTarget.profile;
    final canRenameTeam = report == null
        ? widget.isCaptain
        : report.target == ReportTarget.team;

    return StaffFormDialog(
      title: loc.admin_decision_title(widget.user.nickname),
      submitLabel: loc.admin_decision_submit,
      validate: _validate,
      submit: _submit,
      children: [
        if (report?.canRemove ?? false)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(loc.admin_action_remove_content),
            value: _removes,
            onChanged: (value) => setState(() => _removes = value!),
          ),
        for (final (action, label, isOffered) in [
          (StaffAction.renameUser, loc.admin_action_rename_user, canRenameUser),
          (StaffAction.renameTeam, loc.admin_action_rename_team, canRenameTeam),
        ])
          if (isOffered)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              value: _rename == action,
              onChanged: (value) =>
                  setState(() => _rename = value! ? action : null),
            ),
        if (_rename != null)
          TextField(
            controller: _name,
            maxLength: _rename == StaffAction.renameUser ? 20 : 30,
            decoration: InputDecoration(
              labelText: loc.admin_new_name,
              helperText: _rename == StaffAction.renameUser
                  ? loc.admin_new_name_rules
                  : null,
              helperMaxLines: 2,
            ),
          ),
        RadioGroup<_Sanction>(
          groupValue: _sanction,
          onChanged: (sanction) => setState(() => _sanction = sanction!),
          child: Column(
            children: [
              for (final (sanction, label) in [
                (_Sanction.none, loc.admin_sanction_none),
                (_Sanction.warn, loc.admin_sanction_warn),
                (_Sanction.suspend, loc.admin_sanction_suspend),
              ])
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: sanction,
                  title: Text(label),
                ),
            ],
          ),
        ),
        if (_sanction == _Sanction.suspend)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final days in [..._dayOptions, if (widget.isAdmin) null])
                ChoiceChip(
                  label: Text(
                    days == null
                        ? loc.admin_suspend_forever
                        : loc.admin_suspend_days(days),
                  ),
                  selected: _days == days,
                  onSelected: (_) => setState(() => _days = days),
                ),
            ],
          ),
        TextField(
          controller: _reason,
          maxLength: 500,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: loc.admin_reason,
            helperText: loc.admin_reason_info,
            helperMaxLines: 2,
          ),
        ),
      ],
    );
  }
}
