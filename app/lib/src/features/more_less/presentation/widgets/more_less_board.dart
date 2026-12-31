import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/player_name.dart';

import '../../domain/more_less_game.dart';
import '../more_less_labels.dart';
import 'more_less_scene.dart';

/// Everybody with their goals so far.
class MoreLessBoard extends StatelessWidget {
  const MoreLessBoard({
    super.key,
    required this.me,
    required this.game,
    required this.shown,
    this.turn,
    this.isRevealed = false,
    this.isEnd = false,
  });

  final FriendProfile me;
  final MoreLessGame game;

  /// How many questions count into the goals.
  final int shown;

  /// The question on the screen, null for none.
  final int? turn;

  /// Whether the answers to it can be shown.
  final bool isRevealed;

  /// With both halves, but without the score, which is shown in large already.
  final bool isEnd;

  @override
  Widget build(BuildContext context) {
    final others = game.others;
    return ColoredBox(
      color: AppSkin.of(context).palette.card,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: others.length == 1
                ? _pair(context, others.single)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final player in [game.me, ...others])
                        Expanded(
                          child: _Player(board: this, player: player),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _pair(BuildContext context, MoreLessPlayer other) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final nameStyle = textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w700,
    );
    final mine = game.goalsOf(game.me.seat, shown) ?? 0;
    // A friend who has not played the last question either will play later.
    final isLater =
        shown > 0 && game.goalsOf(other.seat, shown) == null ||
        !game.isLive && !game.isMachine && game.me.seat == 1 && !isEnd;
    final theirs = game.goalsOf(other.seat, shown) ?? 0;
    return Row(
      spacing: 8,
      children: [
        PenaltyFace(profile: me, size: 46),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(loc.more_less_you, style: nameStyle),
              _Marks(board: this, seat: game.me.seat),
            ],
          ),
        ),
        if (!isEnd)
          isLater
              ? Text(
                  '$mine',
                  semanticsLabel: loc.more_less_goals(mine),
                  style: textTheme.headlineSmall,
                )
              : Text(
                  loc.penalty_score(mine, theirs),
                  semanticsLabel: loc.more_less_score_label(mine, theirs),
                  style: textTheme.headlineSmall,
                ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              PlayerName(loc.moreLessName(other), style: nameStyle),
              if (isLater)
                Text(loc.more_less_later_short, style: textTheme.bodySmall)
              else
                _Marks(board: this, seat: other.seat, isRight: true),
            ],
          ),
        ),
        PenaltyFace(profile: other.profile, size: 46),
      ],
    );
  }
}

/// The five questions of the half on the screen; at the end of both.
class _Marks extends StatelessWidget {
  const _Marks({required this.board, required this.seat, this.isRight = false});

  final MoreLessBoard board;
  final int seat;
  final bool isRight;

  @override
  Widget build(BuildContext context) {
    const count = MoreLessGame.turnsPerHalf;
    final turn = board.turn ?? (board.shown == 0 ? 1 : board.shown);
    final last = MoreLessGame.roundOf(turn);
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: isRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        spacing: 3,
        children: [
          for (var round = board.isEnd ? 1 : last; round <= last; round++)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [
                  for (var i = 1; i <= count; i++)
                    if ((round - 1) * count + i case final number
                        when !board.isEnd || round < 3 || number <= board.shown)
                      _mark(context, number),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _mark(BuildContext context, int turn) {
    final palette = AppSkin.of(context).palette;
    if (turn <= board.shown) {
      final goals = board.game.answerOf(seat, turn)?.goals ?? 0;
      if (goals > 1) {
        // The armband made two of it.
        return SizedBox.square(
          dimension: 17,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SceneInk.gold,
              shape: BoxShape.circle,
              border: Border.all(color: SceneInk.step, width: 1.5),
            ),
            child: Center(
              child: Text(
                '$goals',
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: SceneInk.step,
                ),
              ),
            ),
          ),
        );
      }
      return Icon(
        goals > 0 ? Icons.check_circle : Icons.cancel_outlined,
        size: 17,
        color: goals > 0 ? palette.success : palette.error,
      );
    }
    final isMarked = turn == board.turn;
    return Icon(
      isMarked ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      size: 17,
      color: isMarked ? palette.ink : palette.muted,
    );
  }
}

/// One of many: the face, the goals, and what they said to the last question.
class _Player extends StatelessWidget {
  const _Player({required this.board, required this.player});

  final MoreLessBoard board;
  final MoreLessPlayer player;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final game = board.game;
    final goals = game.goalsOf(player.seat, board.shown);
    final size = game.others.length > 4 ? 34.0 : 44.0;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          spacing: 2,
          children: [
            SizedBox(
              width: size + 14,
              height: size + 2,
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: PenaltyFace(
                      profile: player.isMe ? board.me : player.profile,
                      size: size,
                    ),
                  ),
                  if (_badge(context) case final badge?)
                    Align(alignment: Alignment.topRight, child: badge),
                ],
              ),
            ),
            Text(
              loc.moreLessName(player),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              goals == null && board.shown > 0 ? '–' : '${goals ?? 0}',
              style: textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget? _badge(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    final turn = board.turn;
    if (turn == null) return null;
    Widget round(Color color, Widget child) => Container(
      width: 22,
      height: 22,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: palette.card, width: 2),
      ),
      child: child,
    );
    if (board.isRevealed) {
      final answer = board.game.answerOf(player.seat, turn);
      final choice = answer?.choice;
      if (answer == null || choice == null) return null;
      return round(
        answer.isRight ? palette.success : palette.error,
        ChoiceArrow(choice, color: palette.card),
      );
    }
    final hasAnswered = player.isMe
        ? board.game.current?.myChoice != null
        : player.hasAnswered;
    return hasAnswered
        ? round(
            palette.raised,
            FittedBox(child: Icon(Icons.check, color: palette.ink)),
          )
        : null;
  }
}
