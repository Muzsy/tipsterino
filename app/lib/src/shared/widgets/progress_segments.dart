import 'package:flutter/material.dart';

/// How many of a few steps are done, one bar for each.
class ProgressSegments extends StatelessWidget {
  const ProgressSegments({
    super.key,
    required this.done,
    required this.total,
    required this.color,
    required this.restColor,
    this.semanticsLabel,
  });

  final int done;
  final int total;
  final Color color;
  final Color restColor;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    child: Row(
      spacing: 6,
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: i < done ? color : restColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    ),
  );
}
