import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// For [AppBar.leading] on screens without the menu. A browser can open these
/// directly, and then there is no back button. Null when there is one.
Widget? homeButtonWithoutBack(BuildContext context) {
  if (Navigator.of(context).canPop()) return null;
  return IconButton(
    icon: const Icon(Icons.home_outlined),
    tooltip: AppLocalizations.of(context)!.homeTab,
    onPressed: () => GoRouter.of(context).go('/home'),
  );
}
