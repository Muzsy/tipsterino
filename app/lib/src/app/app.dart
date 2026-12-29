import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tipsterino/l10n/app_localizations.dart';

import 'router/app_router.dart';
import '../core/settings/display_settings.dart';
import '../features/bets/bets.dart';
import '../features/guide/guide.dart';
import '../features/notifications/notifications.dart';
import '../features/settings/presentation/state/account_display_provider.dart';
import '../shared/theme/app_theme.dart';

final appLocaleProvider = Provider<Locale?>(
  (ref) => ref.watch(displaySettingsProvider).locale,
);

class TipsterinoApp extends ConsumerWidget {
  const TipsterinoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    // Kept alive from the start, so that signing out deletes the saved slip even
    // if no screen has used it.
    ref.listen(betSlipProvider, (_, _) {});
    ref.listen(accountDisplayProvider, (_, _) {});
    final display = ref.watch(displaySettingsProvider);
    return MaterialApp.router(
      title: 'Tipsterino',
      theme: AppTheme.of(display.look, Brightness.light),
      darkTheme: AppTheme.of(display.look, Brightness.dark),
      themeMode: display.themeMode,
      routerConfig: router,
      builder: (_, child) => GuideHost(
        router: router,
        child: NoticeHost(router: router, child: child!),
      ),
      // With a mouse, the rows of filters could not be dragged sideways, nor a
      // list pulled down to refresh it.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      debugShowCheckedModeBanner: false,
      locale: ref.watch(appLocaleProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
