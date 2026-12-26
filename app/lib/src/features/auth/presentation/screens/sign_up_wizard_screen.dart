import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/progress_segments.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/state/signup_wizard_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/auth_page.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/sign_up_wizard_step1.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/sign_up_wizard_step2.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/sign_up_wizard_step3.dart';

class SignUpWizardScreen extends ConsumerStatefulWidget {
  const SignUpWizardScreen({super.key});

  @override
  ConsumerState<SignUpWizardScreen> createState() => _SignUpWizardScreenState();
}

class _SignUpWizardScreenState extends ConsumerState<SignUpWizardScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _nicknameController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _nicknameController = TextEditingController();
    _emailController.addListener(_onEmailChanged);
    _passwordController.addListener(_onPasswordChanged);
    _nicknameController.addListener(_onNicknameChanged);
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_onEmailChanged)
      ..dispose();
    _passwordController
      ..removeListener(_onPasswordChanged)
      ..dispose();
    _nicknameController
      ..removeListener(_onNicknameChanged)
      ..dispose();
    super.dispose();
  }

  void _onEmailChanged() {
    ref.read(signupWizardProvider.notifier).updateEmail(_emailController.text);
  }

  void _onPasswordChanged() {
    ref
        .read(signupWizardProvider.notifier)
        .updatePassword(_passwordController.text);
  }

  void _onNicknameChanged() {
    ref
        .read(signupWizardProvider.notifier)
        .updateNickname(_nicknameController.text);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(signupWizardProvider);
    final isOffline = !ref.watch(supabaseConfigProvider).isConfigured;

    final palette = AppSkin.of(context).palette;

    return AuthPage(
      title: loc.registerTitle,
      leading: homeButtonWithoutBack(context),
      children: [
        ProgressSegments(
          done: state.stepIndex + 1,
          total: 3,
          color: palette.link,
          restColor: palette.raised,
        ),
        Text(
          _stepTitle(state.stepIndex, loc),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        _buildStepContent(state: state, loc: loc, isOffline: isOffline),
        Row(
          spacing: 12,
          children: [
            if (state.stepIndex > 0)
              TextButton(
                onPressed: () =>
                    ref.read(signupWizardProvider.notifier).previousStep(),
                child: Text(loc.common_back),
              ),
            Expanded(
              child: state.stepIndex == 2
                  ? ElevatedButton(
                      onPressed: _submitEnabled(state, isOffline)
                          ? _onSubmit
                          : null,
                      child: state.isSubmitting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 8,
                              children: [
                                const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                Flexible(
                                  child: Text(loc.auth_signup_submit_loading),
                                ),
                              ],
                            )
                          : Text(loc.auth_signup_submit),
                    )
                  : ElevatedButton(
                      onPressed: _nextEnabled(state, isOffline)
                          ? ref.read(signupWizardProvider.notifier).nextStep
                          : null,
                      child: Text(loc.common_next),
                    ),
            ),
          ],
        ),
      ],
    );
  }

  String _stepTitle(int stepIndex, AppLocalizations loc) {
    switch (stepIndex) {
      case 1:
        return loc.auth_signup_step_profile;
      case 2:
        return loc.auth_signup_step_consent;
      default:
        return loc.auth_signup_step_account;
    }
  }

  Widget _buildStepContent({
    required SignupWizardState state,
    required AppLocalizations loc,
    required bool isOffline,
  }) {
    switch (state.stepIndex) {
      case 0:
        return SignUpWizardStep1(
          state: state,
          loc: loc,
          isOffline: isOffline,
          emailController: _emailController,
          passwordController: _passwordController,
        );
      case 1:
        return SignUpWizardStep2(
          state: state,
          loc: loc,
          isOffline: isOffline,
          nicknameController: _nicknameController,
          onAvatarSelected: ref
              .read(signupWizardProvider.notifier)
              .updateAvatarKey,
        );
      case 2:
        return SignUpWizardStep3(
          state: state,
          loc: loc,
          isOffline: isOffline,
          onAdultChanged: ref.read(signupWizardProvider.notifier).toggleAdult,
          onTermsChanged: (accepted) => ref
              .read(signupWizardProvider.notifier)
              .toggleTermsAccepted(accepted),
          onPrivacyChanged: (accepted) => ref
              .read(signupWizardProvider.notifier)
              .togglePrivacyAccepted(accepted),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  bool _submitEnabled(SignupWizardState state, bool isOffline) {
    if (isOffline) return false;
    if (state.isSubmitting) return false;
    return state.step1Valid && state.step2Valid && state.step3Valid;
  }

  Future<void> _onSubmit() async {
    final success = await ref
        .read(signupWizardProvider.notifier)
        .submitSignUp();
    if (!mounted || !success) return;
    final email = ref.read(signupWizardProvider).email;
    final encodedEmail = Uri.encodeComponent(email);
    context.go('/auth/verify-pending?email=$encodedEmail');
  }

  bool _nextEnabled(SignupWizardState state, bool isOffline) {
    if (isOffline) return false;
    if (state.stepIndex == 0) return state.step1Valid;
    if (state.stepIndex == 1) return state.step2Valid;
    return false;
  }
}
