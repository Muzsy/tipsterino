import 'package:flutter/material.dart';

/// The number of new things on an icon, nothing for 0.
class NewsBadge extends StatelessWidget {
  const NewsBadge({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge.count(
    count: count,
    maxCount: 99,
    isLabelVisible: count > 0,
    child: child,
  );
}
