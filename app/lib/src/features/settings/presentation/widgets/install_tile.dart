import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/browser/installed_page.dart';

/// Whether the app runs in the browser of a phone, where it can still be put on
/// the home screen.
final isInMobileBrowserProvider = Provider<bool>(
  (_) =>
      kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android) &&
      !isInstalledPage(),
);

/// Opens the steps of putting the website on the home screen of the phone.
class InstallTile extends StatelessWidget {
  const InstallTile({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListTile(
      leading: const Icon(Icons.add_to_home_screen),
      title: Text(loc.settings_install),
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(loc.settings_install),
          content: Text(
            defaultTargetPlatform == TargetPlatform.iOS
                ? loc.settings_install_body_ios
                : loc.settings_install_body_android,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
