import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/presentation/auth_error_text.dart';
import 'package:tipsterino/src/features/auth/presentation/state/verify_email_pending_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/auth_page.dart';

/// Waits for the confirmation of a registration. Without [email] it asks for the
/// address first: that is where an expired link leads.
class VerifyEmailPendingScreen extends ConsumerStatefulWidget {
  final String email;

  const VerifyEmailPendingScreen({super.key, required this.email});

  @override
  ConsumerState<VerifyEmailPendingScreen> createState() =>
      _VerifyEmailPendingScreenState();
}

class _VerifyEmailPendingScreenState
    extends ConsumerState<VerifyEmailPendingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  DateTime? _lastSuccessSnackbar;

  bool get _asksForEmail => widget.email.isEmpty;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onResend() async {
    if (_asksForEmail && !_formKey.currentState!.validate()) return;
    await ref
        .read(verifyEmailPendingProvider.notifier)
        .resendEmail(
          _asksForEmail ? _emailController.text.trim() : widget.email,
        );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(verifyEmailPendingProvider);
    final cooldownSeconds = state.cooldownRemainingSeconds;
    final cooldownActive = cooldownSeconds > 0;
    final canResend = cooldownSeconds == 0 && !state.isSending;
    final error = state.error;
    final sendLabel = _asksForEmail
        ? loc.auth_callback_resend
        : loc.auth_verify_pending_resend;
    final resendLabel = cooldownActive
        ? loc.auth_verify_pending_resend_cooldown(cooldownSeconds)
        : sendLabel;

    if (state.lastSuccess != null &&
        state.lastSuccess != _lastSuccessSnackbar) {
      _lastSuccessSnackbar = state.lastSuccess;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc.auth_verify_pending_resend_sent)),
        );
      });
    }

    return AuthPage(
      title: _asksForEmail
          ? loc.auth_verify_request_title
          : loc.auth_verify_pending_title,
      children: [
        if (_asksForEmail) ...[
          Text(loc.auth_verify_request_body),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _emailController,
              decoration: InputDecoration(labelText: loc.emailLabel),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onFieldSubmitted: canResend ? (_) => _onResend() : null,
              validator: (value) =>
                  (value ?? '').contains('@') ? null : loc.invalidEmailError,
            ),
          ),
        ] else
          Text(loc.auth_verify_pending_body(widget.email)),
        ElevatedButton(
          onPressed: canResend ? _onResend : null,
          child: state.isSending
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(sendLabel),
                  ],
                )
              : Text(resendLabel),
        ),
        if (error != null)
          Text(
            loc.confirmationResendError(error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        OutlinedButton(
          onPressed: () => context.go('/auth/login'),
          child: Text(loc.auth_verify_pending_back_to_login),
        ),
      ],
    );
  }
}
