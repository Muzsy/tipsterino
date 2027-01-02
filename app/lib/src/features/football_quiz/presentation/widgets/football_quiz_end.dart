import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_figure.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_notice.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/features/shop/shop.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/paper_rain.dart';
import 'package:tipsterino/src/shared/widgets/ranking_row.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import '../../domain/football_quiz.dart';
import '../football_quiz_screen.dart';
import 'football_quiz_board.dart';

/// Celebratory result screen matching MoreLessEnd and CardBattleEnd.
class FootballQuizEnd extends StatelessWidget {
  const FootballQuizEnd({
    super.key,
    required this.me,
    required this.game,
    required this.onAgain,
    required this.onOther,
  });

  final FriendProfile me;
  final FootballQuizGame game;

  /// Null while a rematch is being started.
  final VoidCallback? onAgain;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final style = skin.style;
    final textTheme = Theme.of(context).textTheme;
    final isWon = game.isWinner;
    final isLost = !game.isWinner && !game.isTied;
    final others = game.others;
    final mine = game.me.score ?? 0;
    final colors = isWon ? style.moreScene : style.lessScene;

    final Widget top;
    if (others.length == 1) {
      final other = others.single;
      final theirs = other.score ?? 0;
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
              profile: other.isMachine ? null : other.profile,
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
          FootballQuizBoard(
            me: me,
            game: game,
            shown: game.revealedTurns.length,
            isEnd: true,
          ),
        ],
      );
    } else {
      top = _Podium(me: me, game: game, colors: colors, isWon: isWon);
    }

    return MoreLessNotice(
      top: top,
      title: loc.footballQuizStatus(game),
      text: game.isMachine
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
                for (final player in game.players)
                  RankingRow(
                    place: game.placeOf(player),
                    avatar: PenaltyFace(
                      profile: !player.isMachine && player.profile.id == game.viewerId
                          ? me
                          : player.isMachine
                          ? null
                          : player.profile,
                      size: 40,
                    ),
                    name: !player.isMachine && player.profile.id == game.viewerId
                        ? loc.more_less_you
                        : player.isMachine
                        ? loc.penalty_machine
                        : player.profile.nickname.isEmpty
                        ? loc.more_less_somebody
                        : player.profile.nickname,
                    score: player.score == null
                        ? '–'
                        : '${player.score}/${game.totalQuestions}',
                    isMe: !player.isMachine && player.profile.id == game.viewerId,
                    fillsWidth: true,
                  ),
              ],
            ),
          ),
        if (game.me.xp > 0)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10,
                children: [
                  Text(
                    loc.badges_xp(game.me.xp),
                    style: textTheme.titleLarge,
                  ),
                  Flexible(child: Text(loc.penalty_xp_won)),
                ],
              ),
            ),
          ),
        Center(
          child: GameReward(game: RewardedGame.footballQuiz, id: game.id),
        ),
        if (game.review.isNotEmpty) _ReviewSection(game: game),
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
}

class _ReviewSection extends StatelessWidget {
  const _ReviewSection({required this.game});

  final FootballQuizGame game;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = AppSkin.of(context).palette;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(
          loc.football_quiz_review_toggle(game.review.length),
          style: textTheme.titleSmall,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, question) in game.review.indexed) ...[
            if (index > 0) const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    question.choice == question.correct
                        ? Icons.check_circle
                        : Icons.cancel_outlined,
                    size: 20,
                    color: question.choice == question.correct
                        ? palette.success
                        : palette.error,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        index < FootballQuizGame.questionCount
                            ? loc.football_quiz_progress(
                                index + 1,
                                FootballQuizGame.questionCount,
                              )
                            : loc.football_quiz_sudden_question(
                                index - FootballQuizGame.questionCount + 1,
                              ),
                        style: textTheme.labelMedium?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                      Text(question.prompt, style: textTheme.titleSmall),
                      if (question.correct case final correct?)
                        Text(
                          loc.football_quiz_correct_option(
                            question.options[correct],
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (question.choice case final choice?
                          when choice != question.correct)
                        Text(
                          loc.football_quiz_your_option(
                            question.options[choice],
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.error,
                          ),
                        ),
                      if (question.machineChoice case final machineChoice?
                          when machineChoice >= 0 &&
                              machineChoice < question.options.length)
                        Text(
                          loc.football_quiz_machine_option(
                            question.options[machineChoice],
                          ),
                          style: textTheme.bodySmall,
                        ),
                      if (question.explanation case final explanation?)
                        Text(explanation, style: textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({
    required this.me,
    required this.game,
    required this.colors,
    required this.isWon,
  });

  final FriendProfile me;
  final FootballQuizGame game;
  final SceneColors colors;
  final bool isWon;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final best = game.players.take(3).toList();
    final order = [
      if (best.length > 1) best[1],
      if (best.isNotEmpty) best.first,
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
    FootballQuizPlayer player,
  ) {
    final style = AppSkin.of(context).style;
    final textTheme = Theme.of(context).textTheme;
    final place = game.placeOf(player);
    final isMe = !player.isMachine && player.profile.id == game.viewerId;
    final (color, height) = switch (place) {
      1 => (SceneInk.gold, 116.0),
      2 => (SceneInk.silver, 90.0),
      _ => (SceneInk.bronze, 68.0),
    };
    final name = isMe
        ? loc.more_less_you
        : player.profile.nickname.isEmpty
        ? loc.more_less_somebody
        : player.profile.nickname;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: 112,
          child: MoreLessFigure(
            profile: isMe ? me : player.profile,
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
                  name,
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
