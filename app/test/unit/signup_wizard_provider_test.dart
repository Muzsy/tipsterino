import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/signup_wizard_provider.dart';

void main() {
  group('SignupWizardState.copyWith', () {
    test('keeps submitError when omitted', () {
      const initial = SignupWizardState(submitError: 'previous error');

      final next = initial.copyWith(isSubmitting: true);

      expect(next.submitError, 'previous error');
      expect(next.isSubmitting, isTrue);
    });

    test('allows explicit submitError reset to null', () {
      const initial = SignupWizardState(submitError: 'previous error');

      final next = initial.copyWith(submitError: null);

      expect(next.submitError, isNull);
    });

    test('updates submitError when a new message is provided', () {
      const initial = SignupWizardState(submitError: 'previous error');

      final next = initial.copyWith(submitError: 'new error');

      expect(next.submitError, 'new error');
    });
  });

  test('a nickname taken while submitting leads back to step 2', () async {
    var isFree = true;
    final container = ProviderContainer(
      overrides: [
        supabaseConfigProvider.overrideWithValue(
          const SupabaseConfiguration(isConfigured: true),
        ),
        nicknameAvailabilityCheckerProvider.overrideWithValue(
          (_) async => isFree,
        ),
        signupSubmitterProvider.overrideWithValue(({
          required String email,
          required String password,
          required String nickname,
          required String avatarKey,
          required String? inviteCode,
        }) async {
          isFree = false;
          throw Exception('Database error saving new user');
        }),
      ],
    );
    addTearDown(container.dispose);
    SignupWizardState state() => container.read(signupWizardProvider);
    final notifier = container.read(signupWizardProvider.notifier)
      ..updateEmail('me@example.com')
      ..updatePassword('Valid!Pass')
      ..updateNickname('hero123')
      ..toggleAdult(true)
      ..toggleTermsAccepted(true)
      ..togglePrivacyAccepted(true)
      ..nextStep()
      ..nextStep();
    // Longer than the wait before the nickname is checked.
    await Future<void>.delayed(const Duration(milliseconds: 500));

    expect(await notifier.submitSignUp(), isFalse);
    expect(state().stepIndex, 1);
    expect(state().nicknameStatus, NicknameAvailabilityStatus.unavailable);
    expect(state().submitError, isNull);
    expect(state().password, 'Valid!Pass');
  });
}
