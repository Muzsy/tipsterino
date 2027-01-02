import 'dart:math';

import 'package:flutter/material.dart';

import 'package:tipsterino/src/features/notifications/notifications.dart';

import '../theme/app_look.dart';
import '../theme/app_skin.dart';
import 'scene.dart';

/// A box with the pattern of the look. Text inside gets a matching colour.
class ScenePanel extends StatelessWidget {
  const ScenePanel({super.key, required this.colors, required this.child});

  final SceneColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: _sceneText(theme.textTheme, colors),
        // What is made for a hero box can be seen here too.
        extensions: [
          ...theme.extensions.values.where((other) => other is! AppSkin),
          skin.copyWith(
            palette: skin.palette.withHero(
              hero: colors.ground,
              onHero: colors.text,
              heroFigure: colors.text,
            ),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.text),
        child: Material(
          clipBehavior: Clip.antiAlias,
          type: MaterialType.canvas,
          color: colors.ground,
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: colors.text),
          shape: _sceneShape(skin),
          child: SceneGround(
            colors: colors,
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

/// Small thin letters look pale on a strong colour with a pattern.
TextTheme _sceneText(TextTheme textTheme, SceneColors colors) {
  final colored = textTheme.apply(
    bodyColor: colors.text,
    displayColor: colors.text,
  );
  return colored.copyWith(
    bodySmall: colored.bodySmall?.copyWith(fontWeight: FontWeight.w700),
  );
}

RoundedRectangleBorder _sceneShape(AppSkin skin) => RoundedRectangleBorder(
  borderRadius: skin.cardRadius,
  side: skin.style.outlineWidth == 0
      ? BorderSide.none
      : BorderSide(color: skin.palette.line, width: skin.style.outlineWidth),
);

/// A scene on its own ground, with a title and a hint.
class ScenePoster extends StatelessWidget {
  const ScenePoster({
    super.key,
    required this.colors,
    required this.scene,
    required this.title,
    required this.hint,
    this.semanticsLabel,
    required this.onTap,
    this.isPale,
    this.isFlat = false,
    this.compact = false,
    this.footer,
  });

  final SceneColors colors;
  final Widget scene;
  final String title;
  final String hint;

  /// Of the title, when the scene tells something too.
  final String? semanticsLabel;

  /// Null when it leads nowhere.
  final VoidCallback? onTap;

  /// Whether the scene is paler. Without a value, when it leads nowhere.
  final bool? isPale;

  /// Whether the scene is beside the text and not above it.
  final bool isFlat;

  /// A small launcher with artwork and a wrapping title.
  final bool compact;

  /// Below the hint.
  final Widget? footer;

  static const _sceneHeight = 136.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = compact
        ? Padding(
            padding: const EdgeInsets.fromLTRB(5, 6, 5, 8),
            child: Text(
              title,
              semanticsLabel: semanticsLabel,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colors.text,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
          )
        : Padding(
            padding: EdgeInsets.all(isFlat ? 16 : 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  title,
                  semanticsLabel: semanticsLabel,
                  style: textTheme.titleLarge?.copyWith(color: colors.text),
                ),
                Text(
                  hint,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                ?footer,
              ],
            ),
          );
    final scene = Opacity(
      opacity: isPale ?? onTap == null ? 0.6 : 1,
      child: this.scene,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      color: colors.ground,
      shape: _sceneShape(AppSkin.of(context)),
      child: Stack(
        children: [
          if (isFlat && !compact)
            SceneGround(
              colors: colors,
              child: DecoratedBox(
                // The pattern fades out behind the text.
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.ground,
                      colors.ground,
                      colors.ground.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.45, 0.8],
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      Expanded(child: text),
                      SizedBox(
                        // Long words of the title need more than a half.
                        width: min(
                          SceneCanvas.size.width,
                          constraints.maxWidth * 0.33,
                        ),
                        height: _sceneHeight,
                        child: scene,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: compact ? 62 : _sceneHeight,
                  child: SceneGround(
                    colors: colors,
                    child: Positioned.fill(child: scene),
                  ),
                ),
                text,
              ],
            ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ),
        ],
      ),
    );
  }
}

/// A card with a picture above its title.
class SceneTile extends StatelessWidget {
  const SceneTile({
    super.key,
    required this.colors,
    required this.art,
    this.news = 0,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.artHeight = 92,
    this.action,
  });

  final SceneColors colors;

  /// Stands on the lower edge of the picture.
  final Widget art;
  final int news;
  final String title;
  final String? subtitle;

  /// Null when it leads nowhere.
  final VoidCallback? onTap;
  final double artHeight;

  /// Goes somewhere else than the tile.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: artHeight,
              child: SceneGround(
                colors: colors,
                child: Positioned.fill(
                  child: ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: art,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Flexible(
                        child: Text(title, style: textTheme.titleMedium),
                      ),
                      if (news > 0) NewsCount(news),
                    ],
                  ),
                  if (subtitle != null)
                    Text(subtitle, style: textTheme.bodySmall),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cards beside each other with the same height, in rows of [columns]. A last
/// one that is alone in its row gets all of it when [fillsLastRow].
class CardGrid extends StatelessWidget {
  const CardGrid({
    super.key,
    required this.columns,
    this.fillsLastRow = false,
    required this.children,
  });

  final int columns;
  final bool fillsLastRow;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < children.length; i += columns)
        if (columns == 1 || fillsLastRow && i == children.length - 1)
          children[i]
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (var j = i; j < i + columns; j++)
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
    ],
  );
}
