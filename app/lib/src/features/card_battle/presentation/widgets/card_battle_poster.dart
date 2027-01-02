import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/small_label.dart';

import '../../domain/card_battle.dart';
import 'club_card_view.dart';

/// The poster of the football cards.
class CardBattlePoster extends StatelessWidget {
  const CardBattlePoster({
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
    final colors = AppSkin.of(context).style.lessScene;
    Widget poster({required bool isFlat}) => ScenePoster(
      colors: colors,
      scene: const _CardsScene(),
      title: loc.card_battle_title,
      hint: loc.card_battle_hint,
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
              loc.card_battle_tag_time,
              loc.card_battle_tag_players,
              loc.card_battle_tag_skill,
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

/// Three cards fanned out.
class _CardsScene extends StatelessWidget {
  const _CardsScene();

  static const _left = ClubCard(
    number: 1,
    club: 'Liverpool',
    goals: 41,
    form: 10,
    place: 2,
    results: 'WDWLW',
  );
  static const _middle = ClubCard(
    number: 2,
    club: 'Barcelona',
    goals: 47,
    form: 12,
    place: 1,
    results: 'WWLWW',
  );
  static const _right = ClubCard(
    number: 3,
    club: 'Dortmund',
    goals: 35,
    form: 10,
    place: 2,
    results: 'WDWWL',
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FittedBox(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: 340,
        height: 250,
        child: Stack(
          children: [
            for (final (index, card) in const [
              (0, _left),
              (2, _right),
              (1, _middle),
            ])
              Positioned(
                left: 95 + (index - 1) * 82,
                top: index == 1 ? 22 : 38,
                child: Transform.rotate(
                  angle: (index - 1) * 0.2,
                  child: PopIn(
                    from: const Offset(0, 0.8),
                    delay: Duration(milliseconds: 100 * index),
                    child: ClubCardView(
                      card: card,
                      isPrevious: false,
                      topic: index == 1 ? CardTopic.goals : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
