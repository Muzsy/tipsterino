import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../auth_error_text.dart';
import '../state/password_reset_providers.dart';
import '../widgets/auth_page.dart';

/// Requests the password reset email. The answer is the same for unknown
/// addresses, so the screen does not reveal who has an account.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  Timer? _timer;
  int _cooldown = 0;
  bool _isSending = false;
  bool _isSent = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final repository = ref.read(passwordResetRepositoryProvider);
    if (repository == null || !_formKey.currentState!.validate()) return;
    final loc = AppLocalizations.of(context)!;

    setState(() {
      _isSending = true;
      _isSent = false;
      _error = null;
    });
    String? error;
    try {
      await repository.requestLink(_emailController.text.trim());
    } catch (exception) {
      error = loc.passwordResetError(exception);
    }
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _isSent = error == null;
      _error = error;
    });
    if (_isSent) _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = ref.read(passwordResetCooldownProvider));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final error = _error;
    final canSend =
        ref.watch(passwordResetRepositoryProvider) != null &&
        !_isSending &&
        _cooldown <= 0;

    return AuthPage(
      title: loc.auth_forgot_password_title,
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(loc.auth_forgot_password_body),
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(labelText: loc.emailLabel),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                onFieldSubmitted: canSend ? (_) => _send() : null,
                validator: (value) =>
                    (value ?? '').contains('@') ? null : loc.invalidEmailError,
              ),
              FilledButton(
                onPressed: canSend ? _send : null,
                child: Text(
                  _cooldown > 0
                      ? loc.auth_forgot_password_send_again(_cooldown)
                      : loc.auth_forgot_password_send,
                ),
              ),
              if (_isSent)
                Text(
                  kIsWeb
                      ? loc.auth_forgot_password_sent
                      : loc.auth_forgot_password_sent_app,
                ),
              if (error != null)
                Text(error, style: TextStyle(color: theme.colorScheme.error)),
              TextButton(
                onPressed: () => context.go('/auth/login'),
                child: Text(loc.auth_callback_back_to_login),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
