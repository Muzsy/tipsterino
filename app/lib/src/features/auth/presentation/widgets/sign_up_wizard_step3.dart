import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/config/app_links.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/auth/presentation/state/signup_wizard_provider.dart';

class SignUpWizardStep3 extends StatelessWidget {
  const SignUpWizardStep3({
    super.key,
    required this.state,
    required this.loc,
    required this.isOffline,
    required this.onAdultChanged,
    required this.onTermsChanged,
    required this.onPrivacyChanged,
    this.termsUrl,
    this.privacyUrl = AppLinks.privacy,
  });

  final SignupWizardState state;
  final AppLocalizations loc;
  final bool isOffline;
  final ValueChanged<bool> onAdultChanged;
  final ValueChanged<bool> onTermsChanged;
  final ValueChanged<bool> onPrivacyChanged;

  /// Null for the terms in the language of the app.
  final String? termsUrl;
  final String privacyUrl;

  @override
  Widget build(BuildContext context) {
    final errorText = state.submitError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryCard(context),
        const SizedBox(height: 16),
        CheckboxListTile(
          value: state.isAdult,
          onChanged: (value) => onAdultChanged(value ?? false),
          title: Text(loc.auth_consent_adult_label),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          value: state.termsAccepted,
          onChanged: (value) => onTermsChanged(value ?? false),
          title: Text(loc.auth_consent_terms_label),
          secondary: _openButton(
            loc.settings_terms,
            termsUrl ?? AppLinks.termsFor(loc.localeName),
          ),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          value: state.privacyAccepted,
          onChanged: (value) => onPrivacyChanged(value ?? false),
          title: Text(loc.auth_consent_privacy_label),
          secondary: _openButton(loc.settings_privacy, privacyUrl),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        if (errorText != null) ...[
          const SizedBox(height: 12),
          Text(
            loc.auth_signup_submit_error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 4),
          Text(
            errorText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        if (isOffline) ...[
          const SizedBox(height: 16),
          const NotConfiguredNotice(),
        ],
      ],
    );
  }

  /// Opens the document, so that it can be read before accepting it. Null when
  /// the build has no address for it.
  Widget? _openButton(String document, String address) {
    if (address.isEmpty) return null;
    return TextButton(
      onPressed: () =>
          launchUrl(Uri.parse(address), mode: LaunchMode.externalApplication),
      child: Text(
        loc.auth_consent_open,
        semanticsLabel: '$document: ${loc.auth_consent_open}',
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryRow(context, loc.emailLabel, state.email),
            _summaryRow(
              context,
              loc.auth_nickname_label,
              state.nickname.isNotEmpty
                  ? state.nickname
                  : loc.auth_nickname_help,
            ),
            _summaryRow(
              context,
              loc.auth_avatar_label,
              loc.avatarName(
                AppSkin.of(context).look,
                ProfileAvatar.shownKey(state.avatarKey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
