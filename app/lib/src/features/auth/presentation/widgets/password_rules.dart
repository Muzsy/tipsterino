import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/password_policy.dart';

/// Lists the password rules that are not met yet.
class PasswordRules extends StatelessWidget {
  const PasswordRules({super.key, required this.policy});

  final PasswordPolicy policy;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final missing = [
      if (!policy.hasMinLength) loc.auth_password_rule_min_length,
      if (!policy.hasUppercase) loc.auth_password_rule_uppercase,
      if (!policy.hasLowercase) loc.auth_password_rule_lowercase,
      if (!policy.hasSpecialChar) loc.auth_password_rule_special,
    ];
    if (missing.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rule in missing)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                const Icon(Icons.circle, size: 8),
                const SizedBox(width: 8),
                Expanded(child: Text(rule)),
              ],
            ),
          ),
      ],
    );
  }
}
