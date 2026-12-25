import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// Takes the place of one block that failed to load; the rest stays usable.
class LoadErrorCard extends StatelessWidget {
  const LoadErrorCard({super.key, this.text, required this.onRetry});

  final String? text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_off),
        title: Text(text ?? loc.home_block_error),
        trailing: TextButton(onPressed: onRetry, child: Text(loc.common_retry)),
      ),
    );
  }
}
