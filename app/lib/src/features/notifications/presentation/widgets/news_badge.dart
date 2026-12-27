import 'package:flutter/material.dart';

/// The number of new things on an icon, nothing for 0.
class NewsBadge extends StatelessWidget {
  const NewsBadge({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      // Held at its end, so that a longer number grows over the icon and not
      // off the screen, as it would with the child inside the Badge.
      PositionedDirectional(
        top: -4,
        end: -8,
        child: Badge.count(
          count: count,
          maxCount: 99,
          isLabelVisible: count > 0,
        ),
      ),
    ],
  );
}
