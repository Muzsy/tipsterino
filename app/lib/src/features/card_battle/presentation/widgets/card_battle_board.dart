import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/player_name.dart';

import '../../domain/card_battle.dart';
import '../card_battle_labels.dart';

/// Both players with their points, of the three they need.
class CardBattleBoard extends StatelessWidget {
  const CardBattleBoard({
    super.key,
    required this.me,
    required this.battle,
    required this.shown,
    this.isLow = false,
  });

  final FriendProfile me;
  final CardBattle battle;

  /// How many rounds count.
  final int shown;

  /// On a low screen.
  final bool isLow;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final nameStyle = textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w700,
    );
    final mine = battle.pointsOf(CardRoundWinner.me, shown);
    final theirs = battle.pointsOf(CardRoundWinner.other, shown);
    return ColoredBox(
      color: AppSkin.of(context).palette.card,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: isLow ? 4 : 10,
            ),
            child: Row(
              spacing: 8,
              children: [
                PenaltyFace(profile: me, size: isLow ? 40 : 46),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(loc.more_less_you, style: nameStyle),
                      _Points(mine),
                    ],
                  ),
                ),
                Text(
                  loc.penalty_score(mine, theirs),
                  semanticsLabel: loc.more_less_score_label(mine, theirs),
                  style: textTheme.headlineSmall,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 4,
                    children: [
                      PlayerName(loc.cardOpponent(battle), style: nameStyle),
                      _Points(theirs),
                    ],
                  ),
                ),
                PenaltyFace(profile: battle.opponent, size: isLow ? 40 : 46),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points(this.points);

  final int points;

  @override
  Widget build(BuildContext context) {
    final AppSkin(:look, :palette) = AppSkin.of(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          for (var i = 0; i < CardBattle.pointsToWin; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: i < points
                    ? palette.success
                    : palette.success.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(
                  look == AppLook.arcade ? 0 : 8,
                ),
                border: Border.all(
                  width: 2,
                  color: i < points ? palette.success : palette.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
