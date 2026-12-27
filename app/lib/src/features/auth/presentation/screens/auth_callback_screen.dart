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

    return AuthPage(
      title: loc.auth_callback_title,
      children: [
        Text(switch (state.status) {
          AuthCallbackStatus.processing => loc.auth_callback_processing,
          AuthCallbackStatus.success => loc.auth_callback_success,
          AuthCallbackStatus.signInNeeded => loc.auth_callback_sign_in_needed,
          AuthCallbackStatus.expired => loc.auth_callback_expired,
          AuthCallbackStatus.tooManyRequests => loc.auth_error_try_later,
          AuthCallbackStatus.connection => loc.auth_error_connection,
          AuthCallbackStatus.error => loc.auth_callback_error_generic,
        }),
        ..._actions(state, loc),
      ],
    );
  }

  List<Widget> _actions(AuthCallbackState state, AppLocalizations loc) {
    final signIn = ElevatedButton(
      onPressed: () => context.go('/auth/login'),
      child: Text(loc.logInButton),
    );
    return switch (state.status) {
      AuthCallbackStatus.processing => const [
        Center(child: CircularProgressIndicator()),
      ],
      AuthCallbackStatus.success => [
        ElevatedButton(
          onPressed: _isLeaving ? null : _start,
          child: Text(loc.auth_callback_continue),
        ),
      ],
      AuthCallbackStatus.signInNeeded => [signIn],
      AuthCallbackStatus.tooManyRequests || AuthCallbackStatus.connection => [
        ElevatedButton(
          onPressed: () => ref
              .read(authCallbackProvider.notifier)
              .process(widget.uri, isRetry: true),
          child: Text(loc.common_retry),
        ),
      ],
      AuthCallbackStatus.expired || AuthCallbackStatus.error => [
        signIn,
        OutlinedButton(
          onPressed: () => context.go(
            Uri(
              path: '/auth/verify-pending',
              queryParameters: {'email': ?state.email},
            ).toString(),
          ),
          child: Text(loc.auth_callback_resend),
        ),
      ],
    };
  }
}
