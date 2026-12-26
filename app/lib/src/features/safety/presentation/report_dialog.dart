import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../data/safety_repository.dart';
import 'safety_providers.dart';

/// Reason and note of a report. Pops with the [ReportResult] once sent.
class ReportDialog extends ConsumerStatefulWidget {
  const ReportDialog({super.key, required this.target, required this.targetId});

  final ReportTarget target;
  final String targetId;

  @override
  ConsumerState<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<ReportDialog> {
  final _note = TextEditingController();
  ReportReason _reason = ReportReason.spam;
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final loc = AppLocalizations.of(context)!;
    final note = _note.text.trim();
    if (_reason == ReportReason.other && note.isEmpty) {
      setState(() => _error = loc.safety_report_note_required);
      return;
    }
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(safetyRepositoryProvider)!
          .report(
            target: widget.target,
            targetId: widget.targetId,
            reason: _reason,
            note: note.isEmpty ? null : note,
          );
      if (mounted) Navigator.of(context).pop(result);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = loc.safety_error;
      });
    }
  }

  String _label(AppLocalizations loc, ReportReason reason) => switch (reason) {
    ReportReason.spam => loc.safety_report_reason_spam,
    ReportReason.offensive => loc.safety_report_reason_offensive,
    ReportReason.offTopic => loc.safety_report_reason_off_topic,
    ReportReason.other => loc.safety_report_reason_other,
  };

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isMessage = switch (widget.target) {
      ReportTarget.message || ReportTarget.teamMessage => true,
      ReportTarget.profile || ReportTarget.team => false,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(switch (widget.target) {
        ReportTarget.message ||
        ReportTarget.teamMessage => loc.safety_report_message,
        ReportTarget.profile => loc.safety_report_profile,
        ReportTarget.team => loc.safety_report_team,
      }),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMessage) ...[
            Text(loc.safety_report_message_info),
            const SizedBox(height: 8),
          ],
          RadioGroup<ReportReason>(
            groupValue: _reason,
            onChanged: (reason) => setState(() => _reason = reason!),
            child: Column(
              children: [
                for (final reason in ReportReason.values)
                  RadioListTile(
                    contentPadding: EdgeInsets.zero,
                    value: reason,
                    title: Text(_label(loc, reason)),
                  ),
              ],
            ),
          ),
          TextField(
            controller: _note,
            maxLength: 500,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: loc.safety_report_note,
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.common_cancel),
        ),
        FilledButton(
          onPressed: _isSending ? null : _send,
          child: Text(loc.safety_report_send),
        ),
      ],
    );
  }
}
