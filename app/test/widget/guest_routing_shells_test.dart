import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/app/router/app_router.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';

Widget _buildApp({required AuthViewState state}) {
  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith(
        (ref) => AuthNotifier(ref, initialState: state, autoListen: false),
      ),
      supabaseConfigProvider.overrideWithValue(
        const SupabaseConfiguration(isConfigured: false),
      ),
    ],
    child: const TipsterinoApp(),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Guest settings route redirects to login', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.unauthenticated)),
    );

    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    router.go('/settings');
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(ElevatedButton, loc.logInButton),
      findsOneWidget,
    );
  });

  testWidgets('Guest bottom nav shows Home-Matches-Tickets-Profile', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.offline)),
    );

    await tester.pumpAndSettle();
    expect(find.text(loc.homeTab), findsWidgets);
    expect(find.text(loc.matchesTab), findsOneWidget);
    expect(find.text(loc.betsTab), findsOneWidget);
    expect(find.text(loc.profileTab), findsOneWidget);
    expect(find.text(loc.forumTab), findsNothing);
  });

  testWidgets('Auth bottom nav shows the same tabs, settings open from the profile', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.authenticated)),
    );

    await tester.pumpAndSettle();
    expect(find.text(loc.homeTab), findsWidgets);
    expect(find.text(loc.matchesTab), findsOneWidget);
    expect(find.text(loc.profileTab), findsOneWidget);
    expect(find.text(loc.betsTab), findsOneWidget);

    await tester.tap(find.text(loc.profileTab));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(loc.settingsTab));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, loc.settingsTab), findsOneWidget);
  });

  testWidgets('Guest opens the matches tab without login', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.unauthenticated)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(loc.matchesTab));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, loc.matchesTab), findsOneWidget);
    expect(find.text(loc.matches_load_error), findsOneWidget);
  });

  testWidgets('Guest legacy routes redirect to shell tabs', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.unauthenticated)),
    );

    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    router.go('/tickets');
    await tester.pumpAndSettle();
    expect(find.text(loc.betsTab), findsWidgets);

    router.go('/leaderboard');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, loc.leaderboardTab), findsOneWidget);
  });

  testWidgets('Guest /auth/register opens registration wizard', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.unauthenticated)),
    );

    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    router.go('/auth/register');
    await tester.pumpAndSettle();
    expect(find.text(loc.auth_signup_step_account), findsWidgets);
  });

  testWidgets('Auth legacy routes redirect to shell tabs', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.authenticated)),
    );

    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    router.go('/tickets');
    await tester.pumpAndSettle();
    expect(find.text(loc.betsTab), findsWidgets);

    router.go('/leaderboard');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, loc.leaderboardTab), findsOneWidget);
  });

  testWidgets('Auth /auth/register redirects to home shell', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.authenticated)),
    );

    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    router.go('/auth/register');
    await tester.pumpAndSettle();
    expect(find.text(loc.homeTab), findsWidgets);
    expect(find.text(loc.auth_signup_step_account), findsNothing);
  });

  testWidgets('A session event keeps the open page', (
    tester,
  ) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.unauthenticated)),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    final router = GoRouter.of(context);
    final auth = ProviderScope.containerOf(
      context,
    ).read(authNotifierProvider.notifier);

    router.go('/matches');
    await tester.pumpAndSettle();
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, loc.matchesTab), findsOneWidget);
  });

  testWidgets('Signing out of a private page leads to login', (tester) async {
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.authenticated)),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    final container = ProviderScope.containerOf(context);

    GoRouter.of(context).go('/settings');
    await tester.pumpAndSettle();
    await container.read(authNotifierProvider.notifier).signOut();
    await tester.pumpAndSettle();
    expect(
      container.read(goRouterProvider).state.uri.toString(),
      '/auth/login',
    );
  });

  testWidgets('A guest on a private page comes back to it by signing in', (
    tester,
  ) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.unauthenticated)),
    );
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    router.go('/settings?a=1');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ElevatedButton, loc.logInButton), findsOneWidget);
    expect(router.state.uri.queryParameters, {'from': '/settings?a=1'});
  });

  testWidgets('Signing in leads only to pages of the app', (tester) async {
    await tester.pumpWidget(
      _buildApp(state: const AuthViewState(status: AuthStatus.authenticated)),
    );
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    for (final (from, target) in [
      ('/settings?a=1', '/settings?a=1'),
      ('/auth/login', '/home'),
      ('//example.com/settings', '/home'),
      ('https://example.com/settings', '/home'),
    ]) {
      router.go(
        Uri(path: '/auth/login', queryParameters: {'from': from}).toString(),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), target);
    }
  });
}
