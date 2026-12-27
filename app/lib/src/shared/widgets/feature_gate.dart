import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';

/// Page of a feature that the server can switch off. While it is off, its
/// address, typed in or from an old link, leads to [fallback].
class FeatureGate extends ConsumerWidget {
  const FeatureGate({
    super.key,
    required this.setting,
    required this.fallback,
    required this.child,
  });

  /// Key of the switch, 1 when it is on.
  final String setting;
  final String fallback;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    if (settings.valueOrNull?[setting] == 1) return child;

    if (settings.hasValue && !settings.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(fallback);
      });
    }
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(),
      body: settings.hasError && !settings.isLoading
          ? MessageView(
              text: loc.unknown_error_try_again,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(appSettingsProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
