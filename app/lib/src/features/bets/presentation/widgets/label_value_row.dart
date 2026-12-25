import 'package:flutter/material.dart';

class LabelValueRow extends StatelessWidget {
  const LabelValueRow(
    this.label,
    this.value, {
    super.key,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        spacing: 16,
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: isStrong ? textTheme.titleMedium : textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
