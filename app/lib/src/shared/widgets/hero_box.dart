import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// The one eye-catching block of a screen. Text inside gets a matching colour.
class HeroBox extends StatelessWidget {
  const HeroBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final color = skin.palette.onHero;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(bodyColor: color, displayColor: color),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: color),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: skin.palette.hero,
            borderRadius: skin.cardRadius,
            border: skin.style.outlineWidth == 0
                ? null
                : Border.all(
                    color: skin.palette.line,
                    width: skin.style.outlineWidth,
                  ),
          ),
          child: child,
        ),
      ),
    );
  }
}
