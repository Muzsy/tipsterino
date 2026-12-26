import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/sign_up_wizard_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/verify_email_pending_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/state/signup_wizard_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/sign_up_wizard_step3.dart';

void main() {
  testWidgets('Step 3 submits only with consents and navigates', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/auth/register',
      routes: [
        GoRoute(
          path: '/auth/register',
          builder: (context, _) => const SignUpWizardScreen(),
        ),
        GoRoute(
          path: '/auth/verify-pending',
          builder: (_, state) => VerifyEmailPendingScreen(
            email: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ],
    );

    bool submitCalled = false;
    Map<String, String>? submittedData;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          nicknameAvailabilityCheckerProvider.overrideWithValue(
            (_) async => true,
          ),
          signupSubmitterProvider.overrideWithValue(({
            required String email,
            required String password,
            required String nickname,
            required String avatarKey,
            required String? inviteCode,
          }) async {
            submitCalled = true;
            submittedData = {
              'email': email,
              'password': password,
              'nickname': nickname,
              'avatarKey': avatarKey,
            };
          }),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );

    await tester.pumpAndSettle();
    final loc = AppLocalizations.of(
      tester.element(find.byType(SignUpWizardScreen)),
    )!;

    await tester.enterText(
      find.widgetWithText(TextField, loc.emailLabel),
      'test@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, loc.passwordLabel),
      'Aa1!aaaa',
    );
    await tester.pumpAndSettle();

    final nextButton = find.widgetWithText(ElevatedButton, loc.common_next);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, loc.auth_nickname_label),
      'hero123',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    expect(find.byType(SignUpWizardStep3), findsOneWidget);

    final submitButton = find.widgetWithText(
      ElevatedButton,
      loc.auth_signup_submit,
    );
    expect(tester.widget<ElevatedButton>(submitButton).onPressed, isNull);

    final checkboxes = find.byType(CheckboxListTile);
    expect(checkboxes, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      expect(tester.widget<ElevatedButton>(submitButton).onPressed, isNull);
      await tester.tap(checkboxes.at(i));
      await tester.pumpAndSettle();
    }
    expect(tester.widget<ElevatedButton>(submitButton).onPressed, isNotNull);

    await tester.tap(submitButton);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(submitCalled, isTrue);
    expect(submittedData, isNotNull);
    expect(submittedData!['nickname'], 'hero123');
    expect(find.text(loc.auth_verify_pending_title), findsWidgets);
  });

  testWidgets('Step 3 clears stale submit error before successful retry', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/auth/register',
      routes: [
        GoRoute(
          path: '/auth/register',
          builder: (context, _) => const SignUpWizardScreen(),
        ),
        GoRoute(
          path: '/auth/verify-pending',
          builder: (_, state) => VerifyEmailPendingScreen(
            email: state.uri.queryParameters['email'] ?? '',
          ),
        ),
      ],
    );

    int submitCalls = 0;
    final secondAttemptCompleter = Completer<void>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          nicknameAvailabilityCheckerProvider.overrideWithValue(
            (_) async => true,
          ),
          signupSubmitterProvider.overrideWithValue(({
            required String email,
            required String password,
            required String nickname,
            required String avatarKey,
            required String? inviteCode,
          }) async {
            submitCalls++;
            if (submitCalls == 1) {
              throw Exception('transient sign up failure');
            }
            await secondAttemptCompleter.future;
          }),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );

    await tester.pumpAndSettle();
    final loc = AppLocalizations.of(
      tester.element(find.byType(SignUpWizardScreen)),
    )!;

    await tester.enterText(
      find.widgetWithText(TextField, loc.emailLabel),
      'test@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, loc.passwordLabel),
      'Aa1!aaaa',
    );
    await tester.pumpAndSettle();

    final nextButton = find.widgetWithText(ElevatedButton, loc.common_next);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, loc.auth_nickname_label),
      'hero123',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    expect(find.byType(SignUpWizardStep3), findsOneWidget);

    final checkboxes = find.byType(CheckboxListTile);
    for (var i = 0; i < 3; i++) {
      await tester.tap(checkboxes.at(i));
      await tester.pumpAndSettle();
    }

    final submitButton = find.widgetWithText(
      ElevatedButton,
      loc.auth_signup_submit,
    );

    await tester.tap(submitButton);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(submitCalls, 1);
    expect(find.text('Exception: transient sign up failure'), findsOneWidget);

    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pump();

    expect(submitCalls, 2);
    expect(find.text('Exception: transient sign up failure'), findsNothing);

    secondAttemptCompleter.complete();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text(loc.auth_verify_pending_title), findsWidgets);
  });

  group('documents', () {
    late AppLocalizations loc;
    final accepted = <String>[];

    Future<void> pumpStep3(
      WidgetTester tester, {
      required String termsUrl,
      required String privacyUrl,
    }) async {
      accepted.clear();
      loc = await AppLocalizations.delegate.load(const Locale('hu'));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SignUpWizardStep3(
              state: const SignupWizardState(),
              loc: loc,
              isOffline: false,
              onAdultChanged: (_) => accepted.add('adult'),
              onTermsChanged: (_) => accepted.add('terms'),
              onPrivacyChanged: (_) => accepted.add('privacy'),
              termsUrl: termsUrl,
              privacyUrl: privacyUrl,
            ),
          ),
        ),
      );
    }

    testWidgets('open from step 3 without accepting them', (tester) async {
      final opened = <Object?>[];
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        opened.add((call.arguments as Map)['url']);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpStep3(
        tester,
        termsUrl: 'https://example.com/terms',
        privacyUrl: 'https://example.com/privacy',
      );

      final buttons = find.text(loc.auth_consent_open);
      expect(buttons, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(buttons.at(i));
        await tester.tap(buttons.at(i));
        await tester.pump();
      }
      expect(opened, [
        'https://example.com/terms',
        'https://example.com/privacy',
      ]);
      expect(accepted, isEmpty);
    });

    testWidgets('have no button without an address', (tester) async {
      await pumpStep3(tester, termsUrl: '', privacyUrl: '');
      expect(find.text(loc.auth_consent_open), findsNothing);
    });
  });
}
