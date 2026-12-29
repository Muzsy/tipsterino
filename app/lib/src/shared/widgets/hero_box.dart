import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// The one eye-catching block of a screen. Text inside gets a matching colour.
class HeroBox extends StatelessWidget {
  const HeroBox({super.key, this.background, required this.child});

  /// A decoration behind the content, up to the edges.
  final Widget? background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final color = skin.palette.onHero;
    final theme = Theme.of(context);
    final background = this.background;
    final content = Padding(padding: const EdgeInsets.all(16), child: child);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(bodyColor: color, displayColor: color),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: color),
        child: Container(
          clipBehavior: background == null ? Clip.none : Clip.antiAlias,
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
          child: background == null
              ? content
              : Stack(
                  children: [
                    Positioned.fill(child: ExcludeSemantics(child: background)),
                    // As wide as the box, the way it is without a background.
                    SizedBox(width: double.infinity, child: content),
                  ],
                ),
        ),
      ),
    );
  }
}
