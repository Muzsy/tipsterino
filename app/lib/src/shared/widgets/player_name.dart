import 'package:flutter/material.dart';

/// A name in a narrow place, on two lines at most. A long word gets smaller
/// letters, and is not broken in the middle.
class PlayerName extends StatelessWidget {
  const PlayerName(this.name, {super.key, this.style});

  final String name;
  final TextStyle? style;

  /// Below this it could not be read, so the end is cut.
  static const _smallest = 0.7;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = DefaultTextStyle.of(context).style.merge(this.style);
      final scaler = MediaQuery.textScalerOf(context);
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      // A pixel for rounding.
      final fit = (constraints.maxWidth - 1) / painter.minIntrinsicWidth;
      painter.dispose();
      return Text(
        name,
        textAlign: TextAlign.center,
        maxLines: fit < _smallest ? 1 : 2,
        softWrap: fit >= _smallest,
        overflow: TextOverflow.ellipsis,
        style: fit >= 1
            ? style
            : style.copyWith(
                fontSize: (style.fontSize ?? 14) * fit.clamp(_smallest, 1.0),
              ),
      );
    },
  );
}
