import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/auth_callback_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/verify_email_pending_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_callback_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/verify_email_pending_provider.dart';

void main() {
  testWidgets('success state surfaces continue CTA', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authCallbackHandlerProvider.overrideWithValue(
            (_) async => AuthCallbackStatus.success,
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AuthCallbackScreen(
            uri: Uri.parse('io.tipsterino://auth-callback/auth/callback'),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text(loc.auth_callback_success), findsOneWidget);
    expect(find.text(loc.auth_callback_continue), findsOneWidget);
  });

  testWidgets('expired state shows login and resend actions', (tester) async {
    final loc = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authCallbackHandlerProvider.overrideWithValue(
            (_) async => AuthCallbackStatus.expired,
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AuthCallbackScreen(
            uri: Uri.parse(
              'io.tipsterino://auth-callback/auth/callback?email=test@example.com',
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text(loc.auth_callback_expired), findsOneWidget);
    expect(find.text(loc.logInButton), findsOneWidget);
    expect(find.text(loc.auth_callback_resend), findsOneWidget);
  });

  testWidgets('a used link leads to a new email without knowing the address', (
    tester,
  ) async {
    final loc = await AppLocalizations.delegate.load(const Locale('hu'));
    final sentTo = <String>[];
    final router = GoRouter(
      initialLocation: '/auth/callback?token_hash=used',
      routes: [
        GoRoute(
          path: '/auth/callback',
          builder: (_, state) => AuthCallbackScreen(uri: state.uri),
        ),
        GoRoute(
          path: '/auth/verify-pending',
          builder: (_, state) => VerifyEmailPendingScreen(
            email: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authCallbackHandlerProvider.overrideWithValue(
            (_) async => AuthCallbackStatus.expired,
          ),
          verifyEmailPendingCooldownProvider.overrideWithValue(0),
          verifyEmailPendingResenderProvider.overrideWithValue(
            ({required String email}) async => sentTo.add(email),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.auth_callback_resend));
    await tester.pumpAndSettle();

    expect(find.text(loc.auth_verify_request_title), findsOneWidget);
    await tester.tap(find.text(loc.auth_callback_resend));
    await tester.pumpAndSettle();
    expect(find.text(loc.invalidEmailError), findsOneWidget);
    expect(sentTo, isEmpty);

    await tester.enterText(find.byType(TextFormField), ' me@example.com ');
    await tester.tap(find.text(loc.auth_callback_resend));
    await tester.pumpAndSettle();
    expect(sentTo, ['me@example.com']);
    expect(find.text(loc.auth_verify_pending_resend_sent), findsOneWidget);
  });

  testWidgets('a failed connection can be retried with the same link', (
    tester,
  ) async {
    final loc = await AppLocalizations.delegate.load(const Locale('hu'));
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authCallbackHandlerProvider.overrideWithValue(
            (_) async => ++calls == 1
                ? AuthCallbackStatus.connection
                : AuthCallbackStatus.success,
          ),
        ],
        child: MaterialApp(
          locale: const Locale('hu'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AuthCallbackScreen(
            uri: Uri.parse('https://tipsterino.hu/auth/callback?token_hash=a'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.auth_error_connection), findsOneWidget);
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.auth_callback_success), findsOneWidget);
  });
}
