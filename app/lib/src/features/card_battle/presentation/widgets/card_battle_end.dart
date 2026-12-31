import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_figure.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_notice.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/paper_rain.dart';

import '../../domain/card_battle.dart';
import '../card_battle_labels.dart';

/// The result, what it brought, and the way to the next game.
class CardBattleEnd extends StatelessWidget {
  const CardBattleEnd({
    super.key,
    required this.me,
    required this.battle,
    required this.onAgain,
    required this.onOther,
  });

  final FriendProfile me;
  final CardBattle battle;

  /// Null while it is being started.
  final VoidCallback? onAgain;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final style = skin.style;
    final isWon = battle.result == ChallengeResult.won;
    final mine = battle.pointsOf(CardRoundWinner.me, CardBattle.lastRound);
    final theirs = battle.pointsOf(CardRoundWinner.other, CardBattle.lastRound);
    final xp = battle.xp > 0 ? battle.xp : battle.nextWinXp;
    final last = battle.rounds.lastOrNull;
    final decider = isWon ? battle.cardOf(last?.number ?? 0) : last?.otherCard;
    return MoreLessNotice(
      top: PenaltyFigures(
        colors: isWon ? style.moreScene : style.lessScene,
        left: MoreLessFigure(
          profile: me,
          pose: isWon ? MoreLessPose.win : MoreLessPose.lose,
        ),
        right: MoreLessFigure(
          profile: battle.opponent,
          pose: isWon ? MoreLessPose.lose : MoreLessPose.win,
        ),
        middle: MoreLessScore(
          loc.penalty_score(mine, theirs),
          label: loc.more_less_score_label(mine, theirs),
        ),
        overlay: isWon ? const PaperRain() : null,
      ),
      title: loc.cardResult(battle),
      text: battle.isTimedOut
          ? isWon
                ? loc.card_battle_timeout_won(loc.cardOpponent(battle))
                : loc.card_battle_timeout_lost
          : decider == null
          ? null
          : loc.card_battle_last_card(cardName(decider)),
      details: [
        if (xp > 0)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10,
                children: [
                  Text(
                    loc.badges_xp(xp),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: battle.xp > 0 ? null : skin.palette.muted,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      battle.xp > 0 ? loc.penalty_xp_won : loc.penalty_xp_next,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Center(
          child: GameReward(game: RewardedGame.cardBattle, id: battle.id),
        ),
      ],
      actions: [
        (label: loc.more_less_rematch, onTap: onAgain),
        (label: loc.more_less_other_opponent, onTap: onOther),
      ],
    );
  }
}
