import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/data/password_reset_repository.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/password_reset_providers.dart';
import 'package:tipsterino/src/features/home/presentation/screens/home_screen.dart';

class _FakeRepository implements PasswordResetRepository {
  final requested = <String>[];
  final opened = <Uri>[];
  final passwords = <String>[];
  PasswordResetFailure? failure;

  void _answer() {
    if (failure case final failure?) throw PasswordResetException(failure);
  }

  @override
  Future<void> requestLink(String email) async {
    requested.add(email);
    _answer();
  }

  @override
  Future<void> openLink(Uri link) async {
    opened.add(link);
    _answer();
  }

  @override
  Future<void> setPassword(String password) async {
    passwords.add(password);
    _answer();
  }
}

void main() {
  final AppLocalizations loc = AppLocalizationsEn();
  late _FakeRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = _FakeRepository();
  });

  Future<void> pumpAt(WidgetTester tester, String location) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.unauthenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          passwordResetRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);
  bool isEnabled(WidgetTester tester, Finder finder) =>
      tester.widget<FilledButton>(finder).onPressed != null;

  testWidgets('login opens the request, which waits before sending again', (
    tester,
  ) async {
    await pumpAt(tester, '/auth/login');
    await tester.tap(find.text(loc.auth_forgot_password_link));
    await tester.pumpAndSettle();

    await tester.tap(button(loc.auth_forgot_password_send));
    await tester.pumpAndSettle();
    expect(find.text(loc.invalidEmailError), findsOneWidget);
    expect(repository.requested, isEmpty);

    await tester.enterText(find.byType(TextFormField), ' me@example.com ');
    await tester.tap(button(loc.auth_forgot_password_send));
    await tester.pump();
    expect(repository.requested, ['me@example.com']);
    expect(find.text(loc.auth_forgot_password_sent_app), findsOneWidget);
    expect(
      isEnabled(tester, button(loc.auth_forgot_password_send_again(60))),
      isFalse,
    );

    await tester.pump(const Duration(seconds: 60));
    await tester.pump();
    expect(isEnabled(tester, button(loc.auth_forgot_password_send)), isTrue);
  });

  testWidgets('a failed request can be repeated at once', (tester) async {
    repository.failure = PasswordResetFailure.connection;
    await pumpAt(tester, '/auth/forgot-password');
    await tester.enterText(find.byType(TextFormField), 'me@example.com');
    await tester.tap(button(loc.auth_forgot_password_send));
    await tester.pumpAndSettle();

    expect(find.text(loc.auth_error_connection), findsOneWidget);
    expect(find.text(loc.auth_forgot_password_sent_app), findsNothing);
    expect(isEnabled(tester, button(loc.auth_forgot_password_send)), isTrue);
  });

  testWidgets('the link opens the form and a valid password is saved', (
    tester,
  ) async {
    await pumpAt(tester, '/auth/callback/reset?code=abc');
    expect(repository.opened.single.queryParameters['code'], 'abc');

    final save = button(loc.auth_reset_password_save);
    await tester.enterText(find.byType(TextFormField), 'short');
    await tester.pump();
    expect(isEnabled(tester, save), isFalse);
    expect(find.text(loc.auth_password_rule_min_length), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Valid!Pass');
    await tester.pump();
    repository.failure = PasswordResetFailure.samePassword;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text(loc.auth_reset_password_same), findsOneWidget);

    repository.failure = null;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.passwords, ['Valid!Pass', 'Valid!Pass']);
    expect(repository.opened, hasLength(1));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(loc.auth_reset_password_saved), findsOneWidget);
  });

  testWidgets('the form stays open when the session changes', (tester) async {
    await pumpAt(tester, '/auth/callback/reset?token_hash=abc');
    final screen = tester.element(find.byType(ResetPasswordScreen));

    // Opening the link signs the user in. Any event of the session will do here.
    await ProviderScope.containerOf(
      screen,
    ).read(authNotifierProvider.notifier).signOut();
    await tester.pumpAndSettle();

    expect(find.byType(ResetPasswordScreen), findsOneWidget);
    expect(repository.opened, hasLength(1));
  });

  testWidgets('an expired link offers a new one', (tester) async {
    repository.failure = PasswordResetFailure.linkExpired;
    await pumpAt(tester, '/auth/callback/reset?error=access_denied');
    expect(find.text(loc.auth_reset_password_link_expired), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);

    await tester.tap(button(loc.auth_reset_password_request_new));
    await tester.pumpAndSettle();
    expect(find.text(loc.auth_forgot_password_body), findsOneWidget);
  });

  testWidgets('without a connection the same link can be opened again', (
    tester,
  ) async {
    repository.failure = PasswordResetFailure.connection;
    await pumpAt(tester, '/auth/callback/reset?code=abc');
    repository.failure = null;
    await tester.tap(button(loc.common_retry));
    await tester.pumpAndSettle();
    expect(repository.opened, hasLength(2));
    expect(find.byType(TextFormField), findsOneWidget);
  });

  testWidgets('the password is hidden until it is revealed', (tester) async {
    await pumpAt(tester, '/auth/register');
    TextField field() => tester.widget<TextField>(find.byType(TextField).last);
    expect(field().obscureText, isTrue);

    await tester.tap(find.byTooltip(loc.auth_password_show));
    await tester.pump();
    expect(field().obscureText, isFalse);
  });
}
