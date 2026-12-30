import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// A few words in a thin frame, for example on a poster or a button.
class SmallLabel extends StatelessWidget {
  const SmallLabel(this.text, {super.key, this.color});

  final String text;

  /// Without a value the colour of the text around it.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? DefaultTextStyle.of(context).style.color!;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppSkin.of(context).controlRadius,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
