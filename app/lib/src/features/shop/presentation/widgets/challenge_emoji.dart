import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/shop.dart';
import '../state/shop_providers.dart';
import 'emoji_choice.dart';
import 'emoji_picture.dart';

/// The emoji of the two players after a challenge. Until the user has sent one,
/// the own ones are there to choose from.
class ChallengeEmoji extends ConsumerStatefulWidget {
  const ChallengeEmoji({
    super.key,
    required this.challengeId,
    required this.style,
    required this.opponentName,
    required this.onSent,
  });

  final String challengeId;
  final ChallengeStyle style;
  final String opponentName;
  final VoidCallback onSent;

  @override
  ConsumerState<ChallengeEmoji> createState() => _ChallengeEmojiState();
}

class _ChallengeEmojiState extends ConsumerState<ChallengeEmoji> {
  bool _isSending = false;

  Future<void> _send(ShopEmoji emoji) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    var isSent = false;
    try {
      isSent = await ref
          .read(shopRepositoryProvider)!
          .sendEmoji(widget.challengeId, emoji);
    } catch (error) {
      debugPrint('Sending the emoji failed: $error');
    }
    if (!mounted) return;
    setState(() => _isSending = false);
    widget.onSent();
    if (isSent) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(loc.unknown_error_try_again)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ChallengeStyle(:myEmoji, :theirEmoji) = widget.style;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (myEmoji != null || theirEmoji != null)
              Row(
                children: [
                  for (final (name, emoji) in [
                    (loc.challenges_you, myEmoji),
                    (widget.opponentName, theirEmoji),
                  ])
                    Expanded(
                      child: emoji == null
                          ? const SizedBox.shrink()
                          : Column(
                              spacing: 4,
                              children: [
                                EmojiPicture(emoji, size: 88),
                                Text(name, textAlign: TextAlign.center),
                              ],
                            ),
                    ),
                ],
              ),
            if (myEmoji == null) ...[
              Text(
                loc.emoji_choose,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              EmojiChoice(onChosen: _isSending ? null : _send),
            ],
          ],
        ),
      ),
    );
  }
}
