import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../state/install_hint_provider.dart';

/// How to put the website on the home screen of the phone. Nothing elsewhere.
class InstallHint extends ConsumerWidget {
  const InstallHint({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(installHintProvider).valueOrNull ?? false)) {
      return const SizedBox.shrink();
    }
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Icon(
                Icons.add_to_home_screen,
                size: 32,
                color: AppSkin.of(context).palette.link,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc.home_install_title, style: textTheme.titleMedium),
                    Text(
                      defaultTargetPlatform == TargetPlatform.iOS
                          ? loc.home_install_body_ios
                          : loc.home_install_body_android,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () => ref.read(installHintProvider.notifier).close(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
