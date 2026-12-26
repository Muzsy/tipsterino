import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// Keeps a screen readable in a wide window: it stays in the middle, at most
/// [maxWidth] wide.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: PlainAppBar(
            isPlain: constraints.maxWidth > maxWidth,
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Gives the title bar the colour of the page, where a coloured strip would end
/// in the middle of the window.
class PlainAppBar extends StatelessWidget {
  const PlainAppBar({super.key, this.isPlain = true, required this.child});

  final bool isPlain;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppSkin.of(context).palette;
    return Theme(
      data: !isPlain
          ? theme
          : theme.copyWith(
              appBarTheme: theme.appBarTheme.copyWith(
                backgroundColor: palette.ground,
                foregroundColor: palette.ink,
                titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
                  color: palette.ink,
                ),
              ),
              tabBarTheme: theme.tabBarTheme.copyWith(
                labelColor: palette.link,
                unselectedLabelColor: palette.muted,
                indicatorColor: palette.link,
              ),
            ),
      child: child,
    );
  }
}
