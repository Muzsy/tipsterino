import 'package:flutter/material.dart';

/// The buttons of a challenge screen, always in reach below the matches.
class ChallengeActions extends StatelessWidget {
  const ChallengeActions({
    super.key,
    required this.text,
    required this.label,
    required this.onPressed,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String text;
  final String label;
  final VoidCallback? onPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final secondaryLabel = this.secondaryLabel;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(text, textAlign: TextAlign.center),
            Row(
              spacing: 8,
              children: [
                if (secondaryLabel != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onSecondary,
                      child: Text(secondaryLabel),
                    ),
                  ),
                Expanded(
                  child: FilledButton(onPressed: onPressed, child: Text(label)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
