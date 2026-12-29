import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/shop.dart';
import '../shop_labels.dart';
import '../state/shop_providers.dart';

/// The sentences of the two players after a challenge. Until the user has sent
/// one, the own ones are there to choose from.
class ChallengePhrases extends ConsumerStatefulWidget {
  const ChallengePhrases({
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
  ConsumerState<ChallengePhrases> createState() => _ChallengePhrasesState();
}

class _ChallengePhrasesState extends ConsumerState<ChallengePhrases> {
  bool _isSending = false;

  Future<void> _send(ChallengePhrase phrase) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _isSending = true);
    var isSent = false;
    try {
      isSent = await ref
          .read(shopRepositoryProvider)!
          .sendPhrase(widget.challengeId, phrase);
    } catch (error) {
      debugPrint('Sending the phrase failed: $error');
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
    final ChallengeStyle(:myPhrase, :theirPhrase) = widget.style;
    final shop = ref.watch(shopProvider).valueOrNull;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (theirPhrase != null)
              _line(widget.opponentName, loc.challengePhrase(theirPhrase)),
            if (myPhrase != null)
              _line(loc.challenges_you, loc.challengePhrase(myPhrase))
            else ...[
              Text(
                loc.phrase_choose,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final phrase in ChallengePhrase.values)
                    if (phrase.pack == null ||
                        (shop?.owns(phrase.pack!) ?? false))
                      OutlinedButton(
                        onPressed: _isSending ? null : () => _send(phrase),
                        child: Text(
                          loc.challengePhrase(phrase),
                          textAlign: TextAlign.center,
                        ),
                      ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _line(String name, String text) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$name: ',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: text),
      ],
    ),
  );
}
