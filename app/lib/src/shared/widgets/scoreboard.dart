import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_look.dart';
import '../theme/app_skin.dart';
import 'paper_rain.dart';
import 'pop_in.dart';
import 'scene_card.dart';

/// A game on its page: a picture, and below it how the game stands. The pattern
/// of the look is behind both.
class ScoreboardPanel extends StatelessWidget {
  const ScoreboardPanel({
    super.key,
    required this.colors,
    required this.picture,
    this.isWon = false,
    required this.children,
  });

  final SceneColors colors;
  final Widget picture;

  /// Paper falls over a won game.
  final bool isWon;

  /// The texts and what else is below the picture.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ScenePanel(
    colors: colors,
    child: Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: picture,
            ),
            FadedGround(
              colors: colors,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(spacing: 6, children: children),
              ),
            ),
          ],
        ),
        if (isWon) const Positioned.fill(child: PaperRain()),
      ],
    ),
  );
}

/// Hides the pattern behind a text at the bottom of a panel.
class FadedGround extends StatelessWidget {
  const FadedGround({super.key, required this.colors, required this.child});

  final SceneColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [colors.ground.withValues(alpha: 0), colors.ground],
        stops: const [0, 0.2],
      ),
    ),
    child: child,
  );
}

/// The two sides beside each other with the score between them, or a ball until
/// there is one.
class ScoreboardSides extends StatelessWidget {
  const ScoreboardSides({
    super.key,
    required this.left,
    required this.right,
    required this.score,
  });

  final Widget left;
  final Widget right;
  final String? score;

  static const _middleHeight = 88.0;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final score = this.score;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(
          child: PopIn(from: const Offset(-0.6, 0), child: left),
        ),
        SizedBox(
          height: _middleHeight,
          width: score == null ? 48 : 104,
          child: Center(
            child: score == null
                ? PopIn(
                    delay: const Duration(milliseconds: 300),
                    child: SvgPicture.asset(
                      skin.look.versusAsset,
                      width: 44,
                      excludeFromSemantics: true,
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      score,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: skin.palette.heroFigure),
                    ),
                  ),
          ),
        ),
        Expanded(
          child: PopIn(
            from: const Offset(0.6, 0),
            delay: const Duration(milliseconds: 100),
            child: right,
          ),
        ),
      ],
    );
  }
}
