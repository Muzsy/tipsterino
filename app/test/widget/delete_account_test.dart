import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/data/account_repository.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/delete_account_screen.dart';
import 'package:tipsterino/src/features/auth/presentation/state/account_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';

class _FakeRepository implements AccountRepository {
  final passwords = <String>[];
  Object answer = DeleteAccountResult.deleted;

  @override
  Future<DeleteAccountResult> deleteAccount(String password) async {
    passwords.add(password);
    if (answer case final DeleteAccountResult result) return result;
    throw answer;
  }
}

void main() {
  final AppLocalizations loc = AppLocalizationsEn();
  late _FakeRepository repository;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = _FakeRepository();
    container = ProviderContainer(
      overrides: [
        authNotifierProvider.overrideWith(
          (ref) => AuthNotifier(
            ref,
            initialState: const AuthViewState(status: AuthStatus.authenticated),
            autoListen: false,
          ),
        ),
        supabaseConfigProvider.overrideWithValue(
          const SupabaseConfiguration(isConfigured: true),
        ),
        accountRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
  });

  AuthStatus status() => container.read(authNotifierProvider).status;

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DeleteAccountScreen(),
      ),
    ),
  );

  Finder button(String label) => find.widgetWithText(FilledButton, label);

  Future<void> submit(WidgetTester tester, {required bool confirm}) async {
    await tester.enterText(find.byType(TextFormField), 'secret');
    await tester.pump();
    await tester.tap(button(loc.delete_account_title));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(confirm ? loc.delete_account_confirm : loc.common_cancel),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nothing happens without a password and a confirmation', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text(loc.delete_account_effect_tickets), findsOneWidget);
    expect(
      tester.widget<FilledButton>(button(loc.delete_account_title)).onPressed,
      isNull,
    );

    await submit(tester, confirm: false);
    expect(repository.passwords, isEmpty);
    expect(status(), AuthStatus.authenticated);
  });

  testWidgets('a refusal or an error keeps the user signed in', (tester) async {
    await pump(tester);
    for (final (answer, message) in [
      (DeleteAccountResult.wrongPassword, loc.delete_account_wrong_password),
      (DeleteAccountResult.tooManyAttempts, loc.auth_error_try_later),
      (Exception('offline'), loc.delete_account_failed),
    ]) {
      repository.answer = answer;
      await submit(tester, confirm: true);
      expect(find.text(message), findsOneWidget);
      expect(status(), AuthStatus.authenticated);
    }
  });

  testWidgets('a deleted account is signed out', (tester) async {
    await pump(tester);
    await submit(tester, confirm: true);
    expect(repository.passwords, ['secret']);
    expect(status(), AuthStatus.unauthenticated);
    expect(find.text(loc.delete_account_done), findsOneWidget);
  });
}
