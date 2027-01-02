import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/small_label.dart';

import '../../domain/more_less_game.dart';
import 'more_less_figure.dart';
import 'more_less_scene.dart';
import 'pile.dart';

/// The poster of the quiz of piles.
class MoreLessPoster extends StatelessWidget {
  const MoreLessPoster({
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
    final colors = AppSkin.of(context).style.moreScene;
    Widget poster({required bool isFlat}) => ScenePoster(
      colors: colors,
      scene: const _PilesScene(),
      title: loc.more_less_title,
      hint: loc.more_less_hint,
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
              loc.more_less_tag_time,
              loc.more_less_tag_players,
              loc.more_less_tag_skill,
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

/// The machine between a small pile and a larger one.
class _PilesScene extends StatelessWidget {
  const _PilesScene();

  static const _items = [
    MoreLessItem(id: 1, name: 'Barcelona', club: 'Barcelona', value: 18),
    MoreLessItem(id: 2, name: 'Real Madrid', club: 'Real Madrid', value: 33),
  ];

  @override
  Widget build(BuildContext context) {
    const topic = MoreLessTopic.goalsFor;
    final layout = PileLayout(AppSkin.of(context).look, topic, 34);
    return ExcludeSemantics(
      child: FittedBox(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: 390,
          height: 322,
          child: Stack(
            children: [
              for (final (index, item) in _items.indexed)
                Positioned(
                  left: index == 0 ? 27 : 233,
                  top: 0,
                  width: 130,
                  height: 322,
                  child: PileColumn(
                    item: item,
                    topic: topic,
                    layout: layout,
                    hasNumber: false,
                  ),
                ),
              const Positioned(
                left: 148,
                top: 196,
                width: 94,
                height: 118,
                child: PopIn(
                  from: Offset(0, 0.3),
                  child: MoreLessFigure(profile: null),
                ),
              ),
              const Positioned(
                left: 165,
                top: 112,
                width: 60,
                height: 60,
                child: PopIn(
                  delay: Duration(milliseconds: 200),
                  child: ChoiceArrow(
                    MoreLessChoice.more,
                    color: SceneInk.chosen,
                    hasOutline: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
