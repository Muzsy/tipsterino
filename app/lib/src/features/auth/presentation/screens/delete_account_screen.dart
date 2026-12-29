import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/membership/membership.dart';

import '../../data/account_repository.dart';
import '../state/account_provider.dart';
import '../state/auth_provider.dart';
import '../widgets/password_field.dart';

/// Explains what deleting the account means and asks for the password.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _controller = TextEditingController();
  bool _isDeleting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _confirm(AppLocalizations loc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.delete_account_confirm_title),
        content: Text(loc.delete_account_confirm_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.common_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.delete_account_confirm),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete() async {
    final loc = AppLocalizations.of(context)!;
    final repository = ref.read(accountRepositoryProvider);
    if (repository == null || !await _confirm(loc) || !mounted) return;

    // Both outlive this screen, which closes as soon as the user is signed out.
    // Of the app: the one of the menu frame is gone after signing out.
    final messenger = context
        .findRootAncestorStateOfType<ScaffoldMessengerState>()!;
    final auth = ref.read(authNotifierProvider.notifier);
    setState(() {
      _isDeleting = true;
      _error = null;
    });

    String? error;
    try {
      error = switch (await repository.deleteAccount(_controller.text)) {
        DeleteAccountResult.deleted => null,
        DeleteAccountResult.wrongPassword => loc.delete_account_wrong_password,
        DeleteAccountResult.tooManyAttempts => loc.auth_error_try_later,
      };
    } catch (_) {
      error = loc.delete_account_failed;
    }
    if (error == null) {
      await auth.signOutLocally();
      messenger.showSnackBar(SnackBar(content: Text(loc.delete_account_done)));
      return;
    }
    if (!mounted) return;
    setState(() {
      _isDeleting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(loc.delete_account_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(loc.delete_account_intro),
          const SizedBox(height: 8),
          for (final effect in [
            loc.delete_account_effect_data,
            loc.delete_account_effect_tickets,
            loc.delete_account_effect_nickname,
            if (ref.watch(membershipProvider).valueOrNull?.membership != null)
              loc.delete_account_effect_membership,
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.remove_circle_outline, color: colors.error),
              title: Text(effect),
            ),
          const SizedBox(height: 16),
          PasswordField(
            controller: _controller,
            label: loc.delete_account_password,
            errorText: _error,
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: _controller.text.isEmpty || _isDeleting ? null : _delete,
            child: Text(loc.delete_account_title),
          ),
        ],
      ),
    );
  }
}
