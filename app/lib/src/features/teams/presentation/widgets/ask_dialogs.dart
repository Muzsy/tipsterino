import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// Whether the user is sure about something that cannot be undone.
Future<bool> askToConfirm(
  BuildContext context, {
  required String question,
  required String action,
}) async {
  final isSure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(question),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(AppLocalizations.of(context)!.common_cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return isSure ?? false;
}

/// Asks for the name of a team, null when the user changed their mind.
Future<String?> askTeamName(
  BuildContext context, {
  required String action,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _TeamNameDialog(action: action, initial: initial),
);

class _TeamNameDialog extends StatefulWidget {
  const _TeamNameDialog({required this.action, required this.initial});

  final String action;
  final String initial;

  @override
  State<_TeamNameDialog> createState() => _TeamNameDialogState();
}

class _TeamNameDialogState extends State<_TeamNameDialog> {
  // The limits of the server.
  static const _minLength = 3;
  static const _maxLength = 30;

  late final _controller = TextEditingController(text: widget.initial);
  bool _isTooShort = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.length < _minLength) {
      setState(() => _isTooShort = true);
    } else {
      Navigator.of(context).pop(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AlertDialog(
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: _maxLength,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: loc.teams_name,
          errorText: _isTooShort ? loc.teams_error_name : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.common_cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
