import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/bet_pick.dart';
import '../bet_labels.dart';

/// The 1, X and 2 buttons of a match with their odds.
class OutcomeButtons extends StatelessWidget {
  const OutcomeButtons({
    super.key,
    required this.odds,
    required this.selected,
    required this.onSelected,
  });

  final double Function(BetOutcome outcome) odds;
  final BetOutcome? selected;

  /// Null while the match cannot be tipped on.
  final void Function(BetOutcome outcome)? onSelected;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      for (final outcome in BetOutcome.values)
        Expanded(child: _button(context, outcome)),
    ],
  );

  Widget _button(BuildContext context, BetOutcome outcome) {
    final isSelected = outcome == selected;
    final onSelected = this.onSelected;
    final colors = Theme.of(context).colorScheme;
    final onPressed = onSelected == null ? null : () => onSelected(outcome);
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          switch (outcome) {
            BetOutcome.home => '1',
            BetOutcome.draw => 'X',
            BetOutcome.away => '2',
          },
          style: Theme.of(context).textTheme.bodySmall?.apply(
            color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
          ),
        ),
        Text(AppLocalizations.of(context)!.odds(odds(outcome))),
      ],
    );
    const style = ButtonStyle(
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    );

    return Semantics(
      selected: isSelected,
      child: isSelected
          ? FilledButton(onPressed: onPressed, style: style, child: child)
          : OutlinedButton(
              onPressed: onPressed,
              style: style.copyWith(
                backgroundColor: WidgetStatePropertyAll(
                  colors.surfaceContainerHighest,
                ),
              ),
              child: child,
            ),
    );
  }
}
