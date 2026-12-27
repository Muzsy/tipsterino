import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/auth/presentation/state/auth_callback_provider.dart';
import 'package:tipsterino/src/features/auth/presentation/widgets/auth_page.dart';
import 'package:tipsterino/src/features/invites/presentation/state/invites_providers.dart';

class AuthCallbackScreen extends ConsumerStatefulWidget {
  final Uri uri;

  const AuthCallbackScreen({super.key, required this.uri});

  @override
  ConsumerState<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends ConsumerState<AuthCallbackScreen> {
  bool _initialized = false;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    _scheduleProcessing();
  }

  void _scheduleProcessing() {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(authCallbackProvider.notifier).process(widget.uri);
    });
  }

  Future<void> _start() async {
    setState(() => _isLeaving = true);
    final path = await ref.read(startPathProvider)();
    if (mounted) context.go(path);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(authCallbackProvider);
    final hasEmail = (state.email?.isNotEmpty ?? false);
    final message = _buildStateMessage(state, loc, hasEmail);

    return AuthPage(
      title: loc.auth_callback_title,
      children: [
        Text(message),
        if (state.message != null && state.message!.isNotEmpty)
          Text(state.message!, style: Theme.of(context).textTheme.bodySmall),
        _buildActionArea(context, state, hasEmail, loc),
      ],
    );
  }

  String _buildStateMessage(
    AuthCallbackState state,
    AppLocalizations loc,
    bool hasEmail,
  ) {
    switch (state.status) {
      case AuthCallbackStatus.processing:
        return loc.auth_callback_processing;
      case AuthCallbackStatus.success:
        return loc.auth_callback_success;
      case AuthCallbackStatus.signInNeeded:
        return loc.auth_callback_sign_in_needed;
      case AuthCallbackStatus.expired:
        return loc.auth_callback_expired;
      case AuthCallbackStatus.error:
        return loc.auth_callback_error_generic;
    }
  }

  Widget _buildActionArea(
    BuildContext context,
    AuthCallbackState state,
    bool hasEmail,
    AppLocalizations loc,
  ) {
    switch (state.status) {
      case AuthCallbackStatus.processing:
        return const Center(child: CircularProgressIndicator());
      case AuthCallbackStatus.success:
        return ElevatedButton(
          onPressed: _isLeaving ? null : _start,
          child: Text(loc.auth_callback_continue),
        );
      case AuthCallbackStatus.signInNeeded:
        return ElevatedButton(
          onPressed: () => context.go('/auth/login'),
          child: Text(loc.logInButton),
        );
      case AuthCallbackStatus.expired:
      case AuthCallbackStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton(
              onPressed: () => context.go('/auth/login'),
              child: Text(loc.auth_callback_back_to_login),
            ),
            if (hasEmail) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.go(
                  '/auth/verify-pending?email=${Uri.encodeQueryComponent(state.email!)}',
                ),
                child: Text(loc.auth_callback_resend),
              ),
            ],
          ],
        );
    }
  }
}
