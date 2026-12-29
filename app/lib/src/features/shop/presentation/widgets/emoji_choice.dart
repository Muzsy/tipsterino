import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/widgets/app_sheet.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import '../state/shop_providers.dart';
import 'emoji_picture.dart';

/// The emoji that the user can send, and the way to the others.
class EmojiChoice extends ConsumerWidget {
  const EmojiChoice({super.key, required this.onChosen, this.onOpenShop});

  /// Null while one is being sent.
  final ValueChanged<ShopEmoji>? onChosen;

  /// Before the shop opens.
  final VoidCallback? onOpenShop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final onChosen = this.onChosen;
    final emoji =
        ref.watch(shopProvider).valueOrNull?.emoji ??
        ShopEmoji.values.where((emoji) => emoji.pack == null).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final one in emoji)
              IconButton(
                tooltip: loc.shopEmoji(one),
                onPressed: onChosen == null ? null : () => onChosen(one),
                icon: ExcludeSemantics(child: EmojiPicture(one, size: 48)),
              ),
          ],
        ),
        if (emoji.length < ShopEmoji.values.length)
          TextButton(
            onPressed: () {
              final router = GoRouter.of(context);
              onOpenShop?.call();
              router.pushNamed('shop');
            },
            child: Text(loc.emoji_more),
          ),
      ],
    );
  }
}

/// Opens the emoji beside the text field of a chat. Nothing without a shop.
class EmojiButton extends ConsumerWidget {
  const EmojiButton({super.key, required this.onChosen});

  /// Null while nothing can be sent.
  final ValueChanged<ShopEmoji>? onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(shopEnabledProvider)) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final onChosen = this.onChosen;
    return IconButton(
      tooltip: loc.emoji_send,
      icon: const Icon(Icons.add_reaction_outlined),
      onPressed: onChosen == null
          ? null
          : () => showAppSheet<void>(
              context,
              title: loc.emoji_send,
              builder: (sheet) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: EmojiChoice(
                  onOpenShop: () => Navigator.of(sheet).pop(),
                  onChosen: (emoji) {
                    Navigator.of(sheet).pop();
                    onChosen(emoji);
                  },
                ),
              ),
            ),
    );
  }
}
