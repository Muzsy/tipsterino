import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// Shown when the app has no server to talk to. Developers read how to set it
/// up, users of a released app only that the service is unavailable.
class NotConfiguredNotice extends StatelessWidget {
  const NotConfiguredNotice({
    super.key,
    this.textAlign = TextAlign.start,
    @visibleForTesting this.isRelease = kReleaseMode,
  });

  final TextAlign textAlign;
  final bool isRelease;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    if (isRelease) {
      return Text(
        loc.service_unavailable,
        style: textTheme.bodyMedium,
        textAlign: textAlign,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Text(
          loc.offlineNotice,
          style: textTheme.bodyMedium,
          textAlign: textAlign,
        ),
        Text(
          loc.offlineDescription,
          style: textTheme.bodySmall,
          textAlign: textAlign,
        ),
      ],
    );
  }
}
