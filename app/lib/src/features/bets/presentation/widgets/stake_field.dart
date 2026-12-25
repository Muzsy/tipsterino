import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../bet_labels.dart';
import 'label_value_row.dart';

/// Stake input with the balance and quick amounts.
class StakeField extends StatefulWidget {
  const StakeField({
    super.key,
    required this.stake,
    required this.onChanged,
    required this.isEnabled,
    this.balance,
    this.min,
    this.max,
    this.errorText,
  });

  final int? stake;
  final ValueChanged<int?> onChanged;
  final bool isEnabled;

  /// Null while unknown, like the limits.
  final int? balance;
  final int? min;
  final int? max;
  final String? errorText;

  @override
  State<StakeField> createState() => _StakeFieldState();
}

class _StakeFieldState extends State<StakeField> {
  late final _controller = TextEditingController(
    text: widget.stake?.toString(),
  );

  @override
  void didUpdateWidget(StakeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The stake also changes from outside: a quick amount or the saved slip.
    if (widget.stake != oldWidget.stake &&
        widget.stake != int.tryParse(_controller.text)) {
      final text = widget.stake?.toString() ?? '';
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final StakeField(:balance, :min, :max) = widget;
    final highest = [?balance, ?max].fold<int?>(
      null,
      (lowest, value) => lowest == null ? value : math.min(lowest, value),
    );
    final quickAmounts = {?min, 50, 100}.where(
      (amount) =>
          amount >= (min ?? 1) && (highest == null || amount <= highest),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (balance != null)
          LabelValueRow(loc.wallet_balance_label, loc.coins(balance)),
        TextField(
          controller: _controller,
          enabled: widget.isEnabled,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(7),
          ],
          decoration: InputDecoration(
            labelText: loc.bet_slip_stake,
            suffixText: 'TippCoin',
            helperText: min == null || max == null
                ? null
                : loc.bet_slip_stake_range(loc.number(min), loc.number(max)),
            errorText: widget.errorText,
            errorMaxLines: 3,
            border: const OutlineInputBorder(),
          ),
          onChanged: (text) => widget.onChanged(int.tryParse(text)),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final amount in quickAmounts)
              ActionChip(
                label: Text(loc.number(amount)),
                onPressed: widget.isEnabled
                    ? () => widget.onChanged(amount)
                    : null,
              ),
            if (highest != null && highest >= (min ?? 1))
              ActionChip(
                label: Text(loc.bet_slip_stake_max),
                onPressed: widget.isEnabled
                    ? () => widget.onChanged(highest)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}
