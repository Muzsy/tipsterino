import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/cup.dart';
import '../cup_labels.dart';
import '../state/cups_providers.dart';

/// The two buttons that answer an invitation into a cup.
class CupAnswer extends ConsumerStatefulWidget {
  const CupAnswer(this.cup, {super.key, this.onDeclined});

  final Cup cup;
  final VoidCallback? onDeclined;

  @override
  ConsumerState<CupAnswer> createState() => _CupAnswerState();
}

class _CupAnswerState extends ConsumerState<CupAnswer> {
  bool _isSending = false;

  Future<void> _answer({required bool accept}) async {
    final loc = AppLocalizations.of(context)!;
    // An answered invitation goes off the screen, and these buttons with it.
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSending = true);
    String? answer;
    try {
      answer = await ref
          .read(cupsRepositoryProvider)!
          .answerInvitation(widget.cup.id, accept: accept);
    } catch (error) {
      debugPrint('Answering the cup invitation failed: $error');
    }
    if (mounted) setState(() => _isSending = false);
    if (answer != null) container.invalidate(cupsProvider);
    if (answer == 'declined') {
      widget.onDeclined?.call();
      return;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            answer == 'joined' || answer == 'member'
                ? loc.cups_joined
                : loc.cupRefusal(answer),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isSending ? null : () => _answer(accept: false),
            child: Text(loc.teams_not_now),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: _isSending ? null : () => _answer(accept: true),
            child: Text(loc.cups_join),
          ),
        ),
      ],
    );
  }
}
