import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/bets.dart';

import 'app_update_provider.dart';

/// Tells that the website has a new release, and loads it. Takes its own place
/// under the screen, so it covers nothing.
class AppUpdateBar extends ConsumerWidget {
  const AppUpdateBar({super.key, required this.location});

  /// Path of the open screen.
  final String location;

  // Not on other screens: reloading would lose a half-written message or form.
  static const _screens = {
    '/home',
    '/matches',
    '/bets',
    '/leaderboard',
    '/play',
    '/profile',
  };

  // The unsubmitted slip has its own bar here.
  static const _slipScreens = {'/home', '/matches'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Always watched, so that checking starts on any screen.
    final isAvailable = ref.watch(appUpdateProvider);
    final hasSlip = ref.watch(
      betSlipProvider.select((slip) => slip.picks.isNotEmpty),
    );
    if (!isAvailable ||
        !_screens.contains(location) ||
        (hasSlip && _slipScreens.contains(location))) {
      return const SizedBox.shrink();
    }

    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  loc.update_available,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: ref.read(reloadPageProvider),
              style: TextButton.styleFrom(
                foregroundColor: colors.onPrimaryContainer,
              ),
              child: Text(loc.update_reload),
            ),
            IconButton(
              onPressed: ref.read(appUpdateProvider.notifier).dismiss,
              tooltip: loc.notice_close,
              color: colors.onPrimaryContainer,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
