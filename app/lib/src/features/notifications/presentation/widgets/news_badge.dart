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
        child: count > 0 ? NewsCount(count) : const SizedBox.shrink(),
      ),
    ],
  );
}

/// The number alone, for beside a text.
class NewsCount extends StatelessWidget {
  const NewsCount(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Badge.count(count: count, maxCount: 99);
}
