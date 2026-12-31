import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/player_name.dart';

import '../../domain/penalty_duel.dart';
import '../penalty_labels.dart';
import 'penalty_figure.dart';

/// Both sides with their kicks so far, and the score between them.
class PenaltyBoard extends StatelessWidget {
  const PenaltyBoard({
    super.key,
    required this.me,
    required this.duel,
    required this.kicks,
    this.isMyTurn,
    this.isEnd = false,
  });

  final FriendProfile me;
  final PenaltyDuel duel;

  /// Those that the user has already seen.
  final List<PenaltyKick> kicks;

  /// Whose next kick is marked. Null for nobody's.
  final bool? isMyTurn;

  /// With every kick, but without the score, which is shown in large already.
  final bool isEnd;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final mine = [
      for (final kick in kicks)
        if (kick.isMine) kick.isGoal,
    ];
    final theirs = [
      for (final kick in kicks)
        if (!kick.isMine) kick.isGoal,
    ];
    final myGoals = mine.where((isGoal) => isGoal).length;
    final theirGoals = theirs.where((isGoal) => isGoal).length;
    final nameStyle = textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w700,
    );
    return ColoredBox(
      color: AppSkin.of(context).palette.card,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 8,
              children: [
                PenaltyFace(profile: me, size: 46),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(loc.penalty_you, style: nameStyle),
                      _Marks(mine, isNext: isMyTurn == true, isEnd: isEnd),
                    ],
                  ),
                ),
                if (!isEnd)
                  Text(
                    loc.penalty_score(myGoals, theirGoals),
                    semanticsLabel: loc.penalty_score_label(
                      myGoals,
                      theirGoals,
                    ),
                    style: textTheme.headlineSmall,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 4,
                    children: [
                      PlayerName(loc.penaltyName(duel), style: nameStyle),
                      _Marks(
                        theirs,
                        isNext: isMyTurn == false,
                        isEnd: isEnd,
                        isRight: true,
                      ),
                    ],
                  ),
                ),
                PenaltyFace(profile: duel.opponent, size: 46),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Five kicks of one side; in sudden death the next five. At the end all of them, five
/// in a row.
class _Marks extends StatelessWidget {
  const _Marks(
    this.goals, {
    required this.isNext,
    required this.isEnd,
    this.isRight = false,
  });

  final List<bool> goals;
  final bool isNext;
  final bool isEnd;
  final bool isRight;

  @override
  Widget build(BuildContext context) {
    const count = PenaltyDuel.kicksPerSide;
    final shown = goals.length + (isNext ? 1 : 0);
    final last = shown == 0 ? 0 : (shown - 1) ~/ count * count;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: isRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        spacing: 3,
        children: [
          for (var from = isEnd ? 0 : last; from <= last; from += count)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [
                  for (var i = from; i < from + count; i++)
                    // Nothing is missing from a sudden death that is over.
                    if (!isEnd || from == 0 || i < goals.length)
                      _mark(context, i),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _mark(BuildContext context, int i) {
    final palette = AppSkin.of(context).palette;
    final isMarked = i == goals.length && isNext;
    return i < goals.length
        ? Icon(
            goals[i] ? Icons.check_circle : Icons.cancel_outlined,
            size: 17,
            color: goals[i] ? palette.success : palette.error,
          )
        : Icon(
            isMarked
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            size: 17,
            color: isMarked ? palette.ink : palette.muted,
          );
  }
}
