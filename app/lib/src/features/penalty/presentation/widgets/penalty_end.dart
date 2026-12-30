import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/paper_rain.dart';

import '../../domain/penalty_duel.dart';
import '../penalty_labels.dart';
import 'penalty_board.dart';
import 'penalty_figure.dart';
import 'penalty_notice.dart';
import 'penalty_scene.dart';

/// The result of a duel, what it brought, and the way to the next one.
class PenaltyEnd extends ConsumerWidget {
  const PenaltyEnd({
    super.key,
    required this.me,
    required this.duel,
    required this.onReplay,
    required this.onAgain,
    required this.onOther,
  });

  final FriendProfile me;
  final PenaltyDuel duel;
  final VoidCallback onReplay;

  /// Null while it is being started.
  final VoidCallback? onAgain;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final textTheme = Theme.of(context).textTheme;
    final isWon = duel.result == ChallengeResult.won;
    final isLost = duel.result == ChallengeResult.lost;
    final colors = isWon
        ? style.penaltyScene
        : isLost
        ? style.machineScene
        : style.friendScene;
    final goals = duel.kicks.where((kick) => kick.isGoal);
    final mine = goals.where((kick) => kick.isMine).length;
    final quip = duel.opponent != null
        ? null
        : isWon
        ? loc.penalty_robot_won
        : loc.penalty_robot_lost;
    final canWatch =
        duel.mode == PenaltyMode.sent &&
        duel.isCreator &&
        duel.kicks.isNotEmpty;
    final xp = duel.xp > 0 ? duel.xp : duel.nextWinXp;
    return ListView(
      children: [
        PenaltyFigures(
          colors: colors,
          left: _figure(me, isWon: isWon, isLost: isLost),
          right: _figure(duel.opponent, isWon: isLost, isLost: isWon),
          middle: FittedBox(
            child: Text(
              loc.penalty_score(mine, goals.length - mine),
              semanticsLabel: loc.penalty_score_label(
                mine,
                goals.length - mine,
              ),
              style: textTheme.headlineSmall?.copyWith(
                color: colors.text,
                fontSize: 40,
              ),
            ),
          ),
          overlay: isWon ? const PaperRain() : null,
        ),
        PenaltyBoard(me: me, duel: duel, kicks: duel.kicks, hasScore: false),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: PenaltyScene.maxWidth),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      loc.penaltyResult(duel),
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  if (quip != null) Text(quip, textAlign: TextAlign.center),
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
                              style: textTheme.titleLarge?.copyWith(
                                color: duel.xp > 0
                                    ? null
                                    : AppSkin.of(context).palette.muted,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                duel.xp > 0
                                    ? loc.penalty_xp_won
                                    : loc.penalty_xp_next,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Center(
                    child: GameReward(game: RewardedGame.penalty, id: duel.id),
                  ),
                  if (canWatch)
                    OutlinedButton(
                      onPressed: onReplay,
                      child: Text(loc.penalty_replay),
                    ),
                  FilledButton(
                    onPressed: onAgain,
                    child: Text(loc.penalty_rematch),
                  ),
                  OutlinedButton(
                    onPressed: onOther,
                    child: Text(loc.penalty_other_opponent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _figure(
    FriendProfile? profile, {
    required bool isWon,
    required bool isLost,
  }) {
    final figure = PenaltyFigure(
      profile: profile,
      pose: isWon ? PenaltyPose.up : PenaltyPose.ready,
    );
    return isLost
        ? Transform.rotate(
            angle: 0.2,
            child: Transform.scale(scale: 0.8, child: figure),
          )
        : figure;
  }
}
