import 'package:flutter/material.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';
import 'package:tipsterino/src/features/auth/presentation/auth_error_text.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/auth_page.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/password_field.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final loc = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(authNotifierProvider.notifier)
          .signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on AuthFailure catch (error) {
      _showError(loc.signInError(error.reason));
    } catch (_) {
      _showError(loc.authGenericError);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isOffline = !ref.watch(supabaseConfigProvider).isConfigured;
    final canSubmit = !isOffline && !_isSubmitting;

    return AuthPage(
      title: loc.loginTitle,
      leading: homeButtonWithoutBack(context),
      children: [
        Text(loc.loginSubtitle),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(labelText: loc.emailLabel),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.isEmpty || !value.contains('@')) {
                    return loc.invalidEmailError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _passwordController,
                label: loc.passwordLabel,
                onSubmitted: canSubmit ? _submit : null,
                validator: (value) =>
                    (value ?? '').isEmpty ? loc.enterPasswordError : null,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => context.push('/auth/forgot-password'),
                  child: Text(loc.auth_forgot_password_link),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: canSubmit ? _submit : null,
                child: Text(loc.logInButton),
              ),
            ],
          ),
        ),
        if (isOffline) const NotConfiguredNotice(),
        TextButton(
          onPressed: () => context.go('/auth/register'),
          child: Text(loc.dontHaveAccountPrompt),
        ),
      ],
    );
  }
}
