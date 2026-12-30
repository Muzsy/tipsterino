import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/staff_decision.dart';
import '../admin_labels.dart';

/// Frame of the forms of the admin page. It stays open until the server did
/// what was asked, and then pops with true.
class StaffFormDialog extends StatefulWidget {
  const StaffFormDialog({
    super.key,
    required this.title,
    required this.children,
    required this.submitLabel,
    required this.validate,
    required this.submit,
  });

  final String title;
  final List<Widget> children;
  final String submitLabel;

  /// What is missing from the form, null when it can be sent.
  final String? Function() validate;
  final Future<StaffRefusal?> Function() submit;

  @override
  State<StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<StaffFormDialog> {
  bool _isSending = false;
  String? _error;

  Future<void> _submit() async {
    final loc = AppLocalizations.of(context)!;
    final missing = widget.validate();
    setState(() {
      _error = missing;
      _isSending = missing == null;
    });
    if (missing != null) return;

    String? error;
    try {
      final refusal = await widget.submit();
      error = refusal == null ? null : loc.refusal(refusal);
    } catch (_) {
      error = loc.unknown_error_try_again;
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = error;
        _isSending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final error = _error;
    return AlertDialog(
      scrollable: true,
      // Little is left of a phone above the keyboard.
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      title: Text(widget.title),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            ...widget.children,
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.of(context).pop(),
          child: Text(loc.common_cancel),
        ),
        FilledButton(
          onPressed: _isSending ? null : _submit,
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}

/// Opens a form and tells when it was done.
Future<bool> openStaffForm(
  BuildContext context,
  Widget dialog, {
  required String doneMessage,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final isDone = await showDialog<bool>(
    context: context,
    builder: (_) => dialog,
  );
  if (isDone != true) return false;
  messenger.showSnackBar(SnackBar(content: Text(doneMessage)));
  return true;
}
