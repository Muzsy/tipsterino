import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/config/app_links.dart';

/// Public pages of the operator, for visitors who cannot open the settings.
/// A page without an address is left out.
class LegalLinks extends StatelessWidget {
  const LegalLinks({
    super.key,
    this.terms,
    this.privacy = AppLinks.privacy,
    this.imprint = AppLinks.imprint,
  });

  /// Null for the terms in the language of the app.
  final String? terms;
  final String privacy;
  final String imprint;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (final (label, address) in [
          (loc.settings_terms, terms ?? AppLinks.termsFor(loc.localeName)),
          (loc.settings_privacy, privacy),
          (loc.home_imprint, imprint),
        ])
          if (address.isNotEmpty)
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(address),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(label),
            ),
      ],
    );
  }
}
