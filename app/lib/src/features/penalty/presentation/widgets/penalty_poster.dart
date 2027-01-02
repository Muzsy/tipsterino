import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/small_label.dart';

import 'penalty_figure.dart';

/// The poster of the penalty duel.
class PenaltyPoster extends StatelessWidget {
  const PenaltyPoster({
    super.key,
    this.onTap,
    this.isFlat,
    this.compact = false,
  });

  /// Null on its own page.
  final VoidCallback? onTap;

  /// Whether the drawing is beside the text. Without a value, where there is room.
  final bool? isFlat;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = AppSkin.of(context).style.penaltyScene;
    Widget poster({required bool isFlat}) => ScenePoster(
      colors: colors,
      scene: const _GoalScene(),
      title: loc.penalty_title,
      hint: loc.penalty_hint,
      isPale: false,
      isFlat: isFlat,
      compact: compact,
      footer: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final tag in [
              loc.penalty_tag_time,
              loc.penalty_tag_players,
              loc.penalty_tag_bluff,
            ])
              SmallLabel(tag, color: colors.text),
          ],
        ),
      ),
      onTap: onTap,
    );
    final isFlat = this.isFlat;
    if (isFlat != null) return poster(isFlat: isFlat);
    return LayoutBuilder(
      builder: (context, constraints) =>
          poster(isFlat: constraints.maxWidth >= 600),
    );
  }
}

/// The machine dives for a ball that goes into the other corner.
class _GoalScene extends StatelessWidget {
  const _GoalScene();

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    return ExcludeSemantics(
      child: FittedBox(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: 210,
          height: 124,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 5,
                top: 14,
                width: 200,
                child: Image.asset(
                  look.penaltyAsset('goal'),
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              ),
              Positioned(
                left: 104,
                top: 24,
                width: 77,
                height: 92,
                child: PopIn(
                  from: const Offset(-0.5, 0.2),
                  child: Transform.rotate(
                    angle: 58 * pi / 180,
                    child: const PenaltyFigure(
                      profile: null,
                      pose: PenaltyPose.up,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 34,
                top: 36,
                width: 34,
                child: PopIn(
                  delay: const Duration(milliseconds: 200),
                  from: const Offset(2, 3),
                  child: SvgPicture.asset(look.ballAsset),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
