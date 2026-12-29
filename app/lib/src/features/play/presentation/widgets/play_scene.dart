import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

/// The ground of a scene with the pattern of the look, behind drawings.
class SceneGround extends StatelessWidget {
  const SceneGround({super.key, required this.colors, this.child});

  final SceneColors colors;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: colors.ground,
    child: Stack(
      children: [
        Positioned.fill(
          child: SvgPicture.asset(
            AppSkin.of(context).look.playAsset('pattern'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(colors.text, BlendMode.srcIn),
            excludeFromSemantics: true,
          ),
        ),
        ?child,
      ],
    ),
  );
}

/// Drawings on the canvas that the scenes of every look share, as large as they
/// fit, on the lower edge.
class SceneCanvas extends StatelessWidget {
  const SceneCanvas({super.key, required this.children});

  static const size = Size(164, 136);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FittedBox(
      alignment: Alignment.bottomCenter,
      child: SizedBox.fromSize(
        size: size,
        child: Stack(children: children),
      ),
    ),
  );
}

/// Cards beside each other with the same height, in rows of [columns]. A last
/// one that is alone in its row gets all of it when [fillsLastRow].
class PlayGrid extends StatelessWidget {
  const PlayGrid({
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
