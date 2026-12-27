import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shrinks the labels of the [NavigationBar] in [child] together, as much as
/// the longest one needs to stay in one line. Left alone, the bar breaks a long
/// word in two on a narrow phone.
class OneLineLabels extends StatelessWidget {
  const OneLineLabels({super.key, required this.labels, required this.child});

  final List<String> labels;
  final Widget child;

  /// Space between neighbouring labels.
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final theme = NavigationBarTheme.of(context);
      final width =
          (constraints.maxWidth - MediaQuery.paddingOf(context).horizontal) /
              labels.length -
          _gap;
      final scale = math.min(1.0, width / _longest(context, theme));
      if (scale == 1) return child;
      return NavigationBarTheme(
        data: theme.copyWith(
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final style = theme.labelTextStyle?.resolve(states);
            return style?.copyWith(
              fontSize: style.fontSize! * scale,
              letterSpacing: (style.letterSpacing ?? 0) * scale,
            );
          }),
        ),
        child: child,
      );
    },
  );

  /// Width of the longest label when selected, which is when it is bold.
  double _longest(BuildContext context, NavigationBarThemeData theme) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      // The bar limits the text size of the device to the same.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    );
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(theme.labelTextStyle?.resolve({WidgetState.selected}));
    var longest = 1.0;
    for (final label in labels) {
      painter
        ..text = TextSpan(text: label, style: style)
        ..layout();
      longest = math.max(longest, painter.width);
    }
    painter.dispose();
    return longest;
  }
}
