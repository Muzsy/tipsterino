import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_notice.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/more_less_game.dart';
import '../more_less_labels.dart';
import 'more_less_board.dart';
import 'more_less_figure.dart';
import 'more_less_notice.dart';
import 'pile.dart';

/// Between two halves: how it stands, and what comes next.
class MoreLessBreak extends StatelessWidget {
  const MoreLessBreak({
    super.key,
    required this.me,
    required this.game,
    required this.shown,
    required this.onNext,
  });

  final FriendProfile me;
  final MoreLessGame game;

  /// The questions so far.
  final int shown;

  /// Null in a live game, which goes on by itself.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final others = game.others;
    final mine = game.goalsOf(game.me.seat, shown) ?? 0;
    final theirs = [
      for (final other in others) ?game.goalsOf(other.seat, shown),
    ];
    final best = theirs.fold(-1, (best, goals) => goals > best ? goals : best);
    final isExtra = shown >= MoreLessGame.turns;
    final next = game.round(MoreLessGame.roundOf(shown + 1));
    final other =
        others
            .where((other) => game.goalsOf(other.seat, shown) == best)
            .firstOrNull ??
        others.firstOrNull;
    return MoreLessNotice(
      top: PenaltyFigures(
        colors: mine >= best ? style.moreScene : style.lessScene,
        left: MoreLessFigure(
          profile: me,
          pose: mine > best && best >= 0 ? MoreLessPose.win : MoreLessPose.idle,
        ),
        right: other == null || best < 0
            ? const SizedBox.shrink()
            : MoreLessFigure(
                profile: other.isMachine
                    ? null
                    : other.profile ??
                          const FriendProfile(id: '', nickname: ''),
                pose: best > mine ? MoreLessPose.win : MoreLessPose.idle,
              ),
        middle: theirs.length == 1
            ? MoreLessScore(
                loc.penalty_score(mine, best),
                label: loc.more_less_score_label(mine, best),
              )
            : MoreLessScore('$mine', label: loc.more_less_goals(mine)),
      ),
      title: isExtra
          ? loc.more_less_next_extra
          : best < 0
          ? loc.more_less_have_goals(mine)
          : mine > best
          ? loc.more_less_leading
          : mine == best
          ? loc.more_less_level
          : loc.more_less_behind,
      details: [
        if (others.length > 1) MoreLessBoard(me: me, game: game, shown: shown),
        if (next != null) _Next(game: game, round: next, isExtra: isExtra),
        if (onNext == null)
          Text(loc.more_less_starts_soon, textAlign: TextAlign.center),
      ],
      actions: [
        if (onNext != null)
          (
            label: isExtra ? loc.more_less_go_extra : loc.more_less_go_second,
            onTap: onNext,
          ),
      ],
    );
  }
}

/// What the next half asks about.
class _Next extends ConsumerWidget {
  const _Next({required this.game, required this.round, required this.isExtra});

  final MoreLessGame game;
  final MoreLessRound round;
  final bool isExtra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final look = AppSkin.of(context).look;
    final pieces =
        ref
            .watch(
              pilePiecesProvider(pileKind(look, round.topic, round.league)),
            )
            .valueOrNull ??
        const [];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          spacing: 14,
          children: [
            SizedBox.square(
              dimension: 56,
              child: pieces.isEmpty
                  ? null
                  : RawImage(
                      image: pieces.first,
                      filterQuality: FilterQuality.medium,
                    ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isExtra)
                    Text(loc.more_less_next_half, style: textTheme.bodySmall),
                  Text(
                    loc.more_less_topic(round.topic.code),
                    style: textTheme.titleLarge,
                  ),
                  Text(
                    '${round.league}, '
                    '${loc.moreLessSeason(game).toLowerCase()}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
