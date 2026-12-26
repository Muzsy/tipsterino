import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../data/password_reset_repository.dart';
import '../../domain/password_policy.dart';
import '../auth_error_text.dart';
import '../state/password_reset_providers.dart';
import '../widgets/password_field.dart';
import '../widgets/password_rules.dart';

/// Opened by the link of the password reset email.
class ResetPasswordScreen extends ConsumerWidget {
  const ResetPasswordScreen({super.key, required this.link});

  final Uri link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final opened = ref.watch(passwordResetLinkProvider(link));

    return Scaffold(
      appBar: AppBar(title: Text(loc.auth_reset_password_title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: opened.when(
            skipLoadingOnRefresh: false,
            loading: () => const Center(child: CircularProgressIndicator()),
            data: (_) => const _NewPasswordForm(),
            error: (error, _) => _LinkError(
              error: error,
              onRetry: () => ref.invalidate(passwordResetLinkProvider(link)),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkError extends StatelessWidget {
  const _LinkError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final canRetry = switch (error) {
      PasswordResetException(:final failure) =>
        failure != PasswordResetFailure.linkExpired,
      _ => true,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(loc.passwordResetError(error)),
        if (canRetry)
          FilledButton(onPressed: onRetry, child: Text(loc.common_retry))
        else
          FilledButton(
            onPressed: () => context.go('/auth/forgot-password'),
            child: Text(loc.auth_reset_password_request_new),
          ),
      ],
    );
  }
}

class _NewPasswordForm extends ConsumerStatefulWidget {
  const _NewPasswordForm();

  @override
  ConsumerState<_NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends ConsumerState<_NewPasswordForm> {
  final _controller = TextEditingController();
  bool _isSaving = false;
  Object? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repository = ref.read(passwordResetRepositoryProvider);
    if (repository == null) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await repository.setPassword(_controller.text);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = error;
      });
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.auth_reset_password_saved),
      ),
    );
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final policy = PasswordPolicy(_controller.text);
    final error = _error;
    final canSave = policy.isValid && !_isSaving;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(loc.auth_reset_password_body),
          PasswordField(
            controller: _controller,
            label: loc.auth_reset_password_new_label,
            isNew: true,
            errorText: error == null ? null : loc.passwordResetError(error),
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: canSave ? _save : null,
          ),
          PasswordRules(policy: policy),
          FilledButton(
            onPressed: canSave ? _save : null,
            child: Text(loc.auth_reset_password_save),
          ),
        ],
      ),
    );
  }
}
