import 'package:flutter/material.dart';

/// A name that always shows whole: in one line when that is still easy to read, otherwise
/// in two, as large as it fits.
class CardName extends StatelessWidget {
  const CardName(this.name, {super.key, required this.style});

  final String name;

  /// With the size it has when there is room.
  final TextStyle style;

  /// In one line it may shrink to this.
  static const _least = 0.82;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largest = style.fontSize!;
      final height = style.height;
      final style2 = DefaultTextStyle.of(context).style.merge(style);
      TextStyle sized(double size, {bool isTwo = false}) =>
          style2.copyWith(fontSize: size, height: isTwo ? 1 : height);
      bool fits(double size, {required bool isTwo}) {
        final words = isTwo ? name.split(' ') : [name];
        final painter = TextPainter(
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        );
        try {
          for (final word in words) {
            painter
              ..text = TextSpan(
                text: word,
                style: sized(size, isTwo: isTwo),
              )
              ..layout();
            // A word is never broken.
            if (painter.width > constraints.maxWidth) return false;
          }
          painter
            ..text = TextSpan(
              text: name,
              style: sized(size, isTwo: isTwo),
            )
            ..layout(maxWidth: constraints.maxWidth);
          return painter.height <= constraints.maxHeight + 0.5 &&
              painter.computeLineMetrics().length <= (isTwo ? 2 : 1);
        } finally {
          painter.dispose();
        }
      }

      var size = largest;
      while (size > largest * _least && !fits(size, isTwo: false)) {
        size -= 0.5;
      }
      final isTwo = !fits(size, isTwo: false);
      if (isTwo) {
        size = largest * 0.95;
        while (size > 5 && !fits(size, isTwo: true)) {
          size -= 0.5;
        }
      }
      return Center(
        child: Text(
          name,
          maxLines: isTwo ? 2 : 1,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: sized(size, isTwo: isTwo),
        ),
      );
    },
  );
}
