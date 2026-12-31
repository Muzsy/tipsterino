import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/paper_rain.dart';
import 'package:tipsterino/src/shared/widgets/ranking_row.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../../domain/more_less_game.dart';
import '../more_less_labels.dart';
import 'more_less_board.dart';
import 'more_less_figure.dart';
import 'more_less_notice.dart';

/// The result, what it brought, and the way to the next game.
class MoreLessEnd extends StatelessWidget {
  const MoreLessEnd({
    super.key,
    required this.me,
    required this.game,
    required this.onAgain,
    required this.onOther,
  });

  final FriendProfile me;
  final MoreLessGame game;

  /// Null while it is being started.
  final VoidCallback? onAgain;
  final VoidCallback onOther;

  static const _allTurns = 1000;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final style = skin.style;
    final textTheme = Theme.of(context).textTheme;
    final isWon = game.result == ChallengeResult.won;
    final isLost = game.result == ChallengeResult.lost;
    final others = game.others;
    final mine = game.goalsOf(game.me.seat, _allTurns) ?? 0;
    final xp = game.xp > 0 ? game.xp : game.nextWinXp;
    final colors = isWon ? style.moreScene : style.lessScene;
    final Widget top;
    if (others.length == 1) {
      final other = others.single;
      final theirs = game.goalsOf(other.seat, _allTurns) ?? 0;
      top = Column(
        children: [
          PenaltyFigures(
            colors: colors,
            left: MoreLessFigure(
              profile: me,
              pose: isWon
                  ? MoreLessPose.win
                  : isLost
                  ? MoreLessPose.lose
                  : MoreLessPose.idle,
            ),
            right: MoreLessFigure(
              profile: other.isMachine
                  ? null
                  : other.profile ?? const FriendProfile(id: '', nickname: ''),
              pose: isWon
                  ? MoreLessPose.lose
                  : isLost
                  ? MoreLessPose.win
                  : MoreLessPose.idle,
            ),
            middle: MoreLessScore(
              loc.penalty_score(mine, theirs),
              label: loc.more_less_score_label(mine, theirs),
            ),
            overlay: isWon ? const PaperRain() : null,
          ),
          MoreLessBoard(me: me, game: game, shown: game.answered, isEnd: true),
        ],
      );
    } else {
      top = _Podium(me: me, game: game, colors: colors, isWon: isWon);
    }
    return MoreLessNotice(
      top: top,
      title: loc.moreLessResult(game),
      text: others.length == 1 && others.single.isMachine
          ? isWon
                ? loc.more_less_robot_won
                : loc.more_less_robot_lost
          : null,
      details: [
        if (others.length > 1)
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final player in _ranked(game))
                  RankingRow(
                    place: player.place,
                    avatar: PenaltyFace(
                      profile: player.isMe ? me : player.profile,
                      size: 40,
                    ),
                    name: loc.moreLessName(player),
                    score: loc.more_less_goals(
                      game.goalsOf(player.seat, _allTurns) ?? 0,
                    ),
                    isMe: player.isMe,
                    fillsWidth: true,
                  ),
              ],
            ),
          ),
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
                      color: game.xp > 0 ? null : skin.palette.muted,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      game.xp > 0 ? loc.penalty_xp_won : loc.penalty_xp_next,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Center(
          child: GameReward(game: RewardedGame.moreLess, id: game.id),
        ),
      ],
      actions: [
        (
          label: others.length > 1
              ? loc.more_less_again
              : loc.more_less_rematch,
          onTap: onAgain,
        ),
        (label: loc.more_less_other_opponent, onTap: onOther),
      ],
    );
  }

  static List<MoreLessPlayer> _ranked(MoreLessGame game) =>
      [game.me, ...game.others]..sort((a, b) {
        final places = (a.place ?? 99).compareTo(b.place ?? 99);
        return places == 0 ? a.seat.compareTo(b.seat) : places;
      });
}

/// The best three on their steps, the first one in the middle.
class _Podium extends StatelessWidget {
  const _Podium({
    required this.me,
    required this.game,
    required this.colors,
    required this.isWon,
  });

  final FriendProfile me;
  final MoreLessGame game;
  final SceneColors colors;
  final bool isWon;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final best = MoreLessEnd._ranked(game).take(3).toList();
    final order = [
      if (best.length > 1) best[1],
      best.first,
      if (best.length > 2) best[2],
    ];
    return SizedBox(
      height: 270,
      child: SceneGround(
        colors: colors,
        child: Positioned.fill(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 6,
                    children: [
                      for (final player in order)
                        Expanded(child: _step(context, loc, player)),
                    ],
                  ),
                ),
              ),
              if (isWon) const Positioned.fill(child: PaperRain()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(
    BuildContext context,
    AppLocalizations loc,
    MoreLessPlayer player,
  ) {
    final style = AppSkin.of(context).style;
    final textTheme = Theme.of(context).textTheme;
    final place = player.place ?? 3;
    final (color, height) = switch (place) {
      1 => (SceneInk.gold, 116.0),
      2 => (SceneInk.silver, 90.0),
      _ => (SceneInk.bronze, 68.0),
    };
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: 112,
          child: MoreLessFigure(
            profile: player.isMe
                ? me
                : player.profile ?? const FriendProfile(id: '', nickname: ''),
            pose: place == 1 ? MoreLessPose.win : MoreLessPose.idle,
          ),
        ),
        Container(
          height: height,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(style.controlRadius.clamp(0, 14)),
            ),
          ),
          child: FittedBox(
            alignment: Alignment.topCenter,
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  '$place.',
                  style: textTheme.headlineSmall?.copyWith(
                    color: SceneInk.step,
                  ),
                ),
                Text(
                  loc.moreLessName(player),
                  style: textTheme.titleSmall?.copyWith(color: SceneInk.step),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
