import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/shared/widgets/legal_links.dart';

void main() {
  late AppLocalizations loc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    loc = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required double width,
    AuthStatus status = AuthStatus.unauthenticated,
  }) async {
    tester.view
      ..physicalSize = Size(width, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  GoRouter router(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  testWidgets('a narrow window has the menu at the bottom', (tester) async {
    await pumpApp(tester, width: 400);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  for (final width in [900.0, 1400.0]) {
    testWidgets('a $width wide window has a side menu that works', (
      tester,
    ) async {
      await pumpApp(tester, width: width);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.text(loc.matchesTab),
        ),
      );
      await tester.pumpAndSettle();
      expect(router(tester).state.uri.path, '/matches');
      expect(
        tester.getSize(find.byType(AppBar)).width,
        lessThanOrEqualTo(1240),
      );
    });
  }

  testWidgets('an unknown address opens the home screen', (tester) async {
    await pumpApp(tester, width: 400, status: AuthStatus.authenticated);
    router(tester).go('/no/such/page');
    await tester.pumpAndSettle();
    expect(router(tester).state.uri.path, '/home');
  });

  testWidgets('the login screen has a way home without a back button', (
    tester,
  ) async {
    await pumpApp(tester, width: 400);
    router(tester).go('/auth/login');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(loc.homeTab));
    await tester.pumpAndSettle();
    expect(router(tester).state.uri.path, '/home');
  });

  testWidgets('legal links without an address are left out', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const LegalLinks(
          terms: 'https://example.com/terms',
          privacy: '',
          imprint: 'https://example.com/imprint',
        ),
      ),
    );
    expect(find.text(loc.settings_terms), findsOneWidget);
    expect(find.text(loc.settings_privacy), findsNothing);
    expect(find.text(loc.home_imprint), findsOneWidget);
  });
}
