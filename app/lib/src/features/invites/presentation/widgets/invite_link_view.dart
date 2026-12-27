import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../state/invites_providers.dart';

/// An invite link to send to friends: sharing, copying and replacing it.
class InviteLinkView extends ConsumerWidget {
  const InviteLinkView({
    super.key,
    required this.link,
    required this.intro,
    required this.message,
    required this.replaceLabel,
    required this.replaceQuestion,
    required this.replacedText,
    required this.onReplace,
    this.isMain = true,
  });

  final String link;
  final String intro;

  /// What is sent with the link.
  final String Function(String link) message;
  final String replaceLabel;
  final String replaceQuestion;
  final String replacedText;

  /// Null for a user who may not replace the link.
  final Future<void> Function()? onReplace;

  /// Whether this is what the page is for, not only one more way.
  final bool isMain;

  void _show(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(shareTextProvider)(message(link));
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

  Future<void> _replace(
    BuildContext context,
    Future<void> Function() replace,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(replaceQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(replaceLabel),
          ),
        ],
      ),
    );
    if (isSure != true) return;
    String message;
    try {
      await replace();
      message = replacedText;
    } catch (error) {
      debugPrint('Replacing the invite failed: $error');
      message = loc.unknown_error_try_again;
    }
    if (!context.mounted) return;
    _show(context, message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final onReplace = this.onReplace;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [Text(intro), SelectableText(link)],
    );
    void share() => _share(context, ref);
    const shareIcon = Icon(Icons.share);
    final shareLabel = Text(loc.invites_share);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        isMain ? HeroBox(child: text) : text,
        const SizedBox(height: 16),
        isMain
            ? FilledButton.icon(
                onPressed: share,
                icon: shareIcon,
                label: shareLabel,
              )
            : OutlinedButton.icon(
                onPressed: share,
                icon: shareIcon,
                label: shareLabel,
              ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _copy(context),
          icon: const Icon(Icons.copy),
          label: Text(loc.invites_copy),
        ),
        if (onReplace != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _replace(context, onReplace),
            child: Text(replaceLabel),
          ),
        ],
      ],
    );
  }
}
