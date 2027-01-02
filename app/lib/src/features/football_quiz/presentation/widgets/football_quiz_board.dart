import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/player_name.dart';

import '../../domain/football_quiz.dart';

/// Top scoreboard showing both sides, question marks, and live score — matching
/// More or Less / Penalty / Card Battle.
class FootballQuizBoard extends StatelessWidget {
  const FootballQuizBoard({
    super.key,
    required this.me,
    required this.game,
    required this.shown,
    this.activeIndex,
    this.isEnd = false,
  });

  final FriendProfile me;
  final FootballQuizGame game;

  /// Number of questions whose outcomes have been revealed so far.
  final int shown;

  /// Zero-based index of the question currently on screen, or null.
  final int? activeIndex;

  /// On the end screen the large score is shown above in PenaltyFigures.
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
                          child: _GroupPlayer(
                            me: me,
                            game: game,
                            player: player,
                            shown: shown,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _pair(BuildContext context, FootballQuizPlayer other) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final nameStyle = textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w700,
    );
    final hasTurns = game.revealedTurns.isNotEmpty;
    final mine = hasTurns
        ? game.myScoreUpTo(shown)
        : (game.me.score ?? 0);
    final theirs = other.isMachine
        ? (hasTurns ? game.machineScoreUpTo(shown) : (other.score ?? 0))
        : (other.score ?? 0);
    final isLater = !other.isMachine && !game.isFinished;
    final otherName = other.isMachine
        ? loc.penalty_machine
        : other.profile.nickname.isEmpty
        ? loc.more_less_somebody
        : other.profile.nickname;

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
              _Marks(
                game: game,
                shown: shown,
                activeIndex: activeIndex,
                isMachineSide: false,
                isEnd: isEnd,
              ),
            ],
          ),
        ),
        if (!isEnd)
          isLater
              ? Text(
                  '${game.answered}/${FootballQuizGame.questionCount}',
                  style: textTheme.titleLarge,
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
              PlayerName(otherName, style: nameStyle),
              if (isLater)
                Text(loc.more_less_later_short, style: textTheme.bodySmall)
              else if (other.isMachine)
                _Marks(
                  game: game,
                  shown: shown,
                  activeIndex: activeIndex,
                  isMachineSide: true,
                  isEnd: isEnd,
                  isRight: true,
                )
              else
                Text(
                  other.score == null
                      ? '–'
                      : '${other.score}/${game.totalQuestions}',
                  style: textTheme.bodySmall,
                ),
            ],
          ),
        ),
        PenaltyFace(profile: other.isMachine ? null : other.profile, size: 46),
      ],
    );
  }
}

class _Marks extends StatelessWidget {
  const _Marks({
    required this.game,
    required this.shown,
    required this.activeIndex,
    required this.isMachineSide,
    required this.isEnd,
    this.isRight = false,
  });

  final FootballQuizGame game;
  final int shown;
  final int? activeIndex;
  final bool isMachineSide;
  final bool isEnd;
  final bool isRight;

  @override
  Widget build(BuildContext context) {
    final total = isEnd
        ? game.totalQuestions
        : (activeIndex != null && activeIndex! >= FootballQuizGame.questionCount
              ? activeIndex! + 1
              : FootballQuizGame.questionCount);
    final rows = <(int, int)>[
      (0, FootballQuizGame.questionCount),
      for (var start = FootballQuizGame.questionCount;
          start < total;
          start += FootballQuizGame.questionCount)
        (start, (start + FootballQuizGame.questionCount).clamp(0, total)),
    ];
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: isRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        spacing: 3,
        children: [
          for (final (start, end) in rows)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [
                  for (var index = start; index < end; index++)
                    _mark(context, index),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _mark(BuildContext context, int index) {
    final palette = AppSkin.of(context).palette;
    final turns = game.revealedTurns;
    if (index < shown && index < turns.length) {
      final q = turns[index];
      final picked = isMachineSide ? q.machineChoice : q.choice;
      final isCorrect = picked != null && picked == q.correct;
      return Icon(
        isCorrect ? Icons.check_circle : Icons.cancel_outlined,
        size: 17,
        color: isCorrect ? palette.success : palette.error,
      );
    }
    if (!isMachineSide && index < game.answered) {
      return Icon(Icons.check_circle_outline, size: 17, color: palette.ink);
    }
    final isCurrent = index == activeIndex;
    return Icon(
      isCurrent ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      size: 17,
      color: isCurrent ? palette.ink : palette.muted,
    );
  }
}

class _GroupPlayer extends StatelessWidget {
  const _GroupPlayer({
    required this.me,
    required this.game,
    required this.player,
    required this.shown,
  });

  final FriendProfile me;
  final FootballQuizGame game;
  final FootballQuizPlayer player;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final isMe = !player.isMachine && player.profile.id == game.viewerId;
    final size = game.others.length > 4 ? 34.0 : 44.0;
    final name = isMe
        ? loc.more_less_you
        : player.isMachine
        ? loc.penalty_machine
        : player.profile.nickname.isEmpty
        ? loc.more_less_somebody
        : player.profile.nickname;
    final scoreText = player.score != null
        ? '${player.score}'
        : isMe && shown > 0
        ? '$shown/${FootballQuizGame.questionCount}'
        : '–';
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          spacing: 2,
          children: [
            PenaltyFace(
              profile: isMe
                  ? me
                  : player.isMachine
                  ? null
                  : player.profile,
              size: size,
            ),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(scoreText, style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
