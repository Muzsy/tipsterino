import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/widgets/message_view.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';
import 'package:tipsterino/src/shared/widgets/home_button.dart';

import '../state/invites_providers.dart';

/// The user's own invite link, to send to friends.
class InviteFriendsScreen extends ConsumerWidget {
  const InviteFriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(inviteCodeProvider);
    final code = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: homeButtonWithoutBack(context),
        title: Text(loc.invites_title),
      ),
      body: code != null && !state.hasError
          ? _Link(inviteLink(code))
          : state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : MessageView(
              text: loc.invites_load_error,
              actionLabel: loc.common_retry,
              onAction: () => ref.invalidate(inviteCodeProvider),
            ),
    );
  }
}

class _Link extends ConsumerWidget {
  const _Link(this.link);

  final String link;

  void _show(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await ref.read(shareTextProvider)(loc.invites_message(link));
    } catch (error) {
      // Not every browser can share.
      debugPrint('Sharing the invite failed: $error');
      if (context.mounted) await _copy(context);
    }
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;
    _show(context, AppLocalizations.of(context)!.invites_copied);
  }

  Future<void> _replace(BuildContext context, WidgetRef ref) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(loc.invites_replace_question),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.invites_replace),
          ),
        ],
      ),
    );
    if (isSure != true) return;
    String message;
    try {
      await ref.read(invitesRepositoryProvider)!.replaceCode();
      message = loc.invites_replaced;
    } catch (error) {
      debugPrint('Replacing the invite failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!context.mounted) return;
    ref.invalidate(inviteCodeProvider);
    _show(context, message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        HeroBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [Text(loc.invites_intro), SelectableText(link)],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => _share(context, ref),
          icon: const Icon(Icons.share),
          label: Text(loc.invites_share),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _copy(context),
          icon: const Icon(Icons.copy),
          label: Text(loc.invites_copy),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _replace(context, ref),
          child: Text(loc.invites_replace),
        ),
      ],
    );
  }
}
