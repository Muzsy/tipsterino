import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// Password input, hidden until the user reveals it.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.isNew = false,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.validator,
  });

  final TextEditingController controller;
  final String label;

  /// Whether the user chooses a password here instead of entering the current
  /// one.
  final bool isNew;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  /// Runs on the Enter key.
  final VoidCallback? onSubmitted;
  final FormFieldValidator<String>? validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _isHidden = true;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return TextFormField(
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        errorMaxLines: 3,
        suffixIcon: IconButton(
          icon: Icon(_isHidden ? Icons.visibility : Icons.visibility_off),
          tooltip: _isHidden ? loc.auth_password_show : loc.auth_password_hide,
          onPressed: () => setState(() => _isHidden = !_isHidden),
        ),
      ),
      obscureText: _isHidden,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onChanged: widget.onChanged,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      validator: widget.validator,
    );
  }
}
