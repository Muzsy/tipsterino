import 'package:flutter/material.dart';

/// Keeps a screen readable in a wide window: it stays in the middle, at most
/// [maxWidth] wide.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 760});

  /// For screens with a short form.
  const ContentWidth.form({super.key, required this.child}) : maxWidth = 480;

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  );
}
