import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/src/features/football_quiz/presentation/football_quiz_screen.dart';
import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/card_battle/domain/card_battle.dart';
import 'package:tipsterino/src/features/card_battle/presentation/card_battle_labels.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/challenge_labels.dart';
import 'package:tipsterino/src/features/cups/presentation/cup_labels.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/trophy_picture.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/machine/presentation/machine_labels.dart';
import 'package:tipsterino/src/features/more_less/domain/more_less_game.dart';
import 'package:tipsterino/src/features/more_less/presentation/more_less_labels.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/penalty/domain/penalty_duel.dart';
import 'package:tipsterino/src/features/penalty/presentation/penalty_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/shop/presentation/widgets/team_crest.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/features/teams/teams.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';

import '../../domain/play_game.dart';

/// Games below each other, or beside each other where there is room.
class PlayGameGrid extends StatelessWidget {
  const PlayGameGrid({super.key, required this.games, required this.now});

  final List<PlayGame> games;
  final DateTime now;

  /// From this width there are columns.
  static const _wideFrom = 600.0;
  static const _maxColumns = 3;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < _wideFrom || games.isEmpty
          ? 1
          : min(games.length, _maxColumns);
      return CardGrid(
        columns: columns,
        children: [
          for (final game in games)
            PlayGameTile(game: game, now: now, isNarrow: columns > 2),
        ],
      );
    },
  );
}

/// A game like a scoreboard: the user, how it stands, and who is on the other
/// side. Tapping it opens the tips while they are missing, the details
/// otherwise.
class PlayGameTile extends ConsumerWidget {
  const PlayGameTile({
    super.key,
    required this.game,
    required this.now,
    this.isNarrow = false,
  });

  final PlayGame game;
  final DateTime now;

  /// Whether the text is below the two sides and not between them.
  final bool isNarrow;

  static const _pictureSize = 52.0;

  /// How much of the colour of the kind is on the card.
  static const tint = 0.1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final news = ref.watch(newsProvider.select((news) => news.challengeIds));
    final penaltyNews = ref.watch(
      newsProvider.select((news) => news.penaltyIds),
    );
    final moreLessNews = ref.watch(
      newsProvider.select((news) => news.moreLessIds),
    );
    final footballQuizNews = ref.watch(
      newsProvider.select((news) => news.footballQuizIds),
    );
    final cardNews = ref.watch(
      newsProvider.select((news) => news.cardBattleIds),
    );
    final me = ref.watch(profileProvider(null)).valueOrNull?.profile;
    final isWaiting = game.isWaitingAt(now);
    final myAvatar = me == null
        ? CircleAvatar(
            radius: _pictureSize / 2,
            backgroundColor: skin.palette.tint,
          )
        : ProfileAvatar(profile: me, radius: _pictureSize / 2);
    // A result says who it was against, so it needs no title.
    final (mine, theirs, title, status, score, isNew) = switch (game) {
      ChallengeGame(:final challenge) => (
        myAvatar,
        ProfileAvatar(profile: challenge.opponent, radius: _pictureSize / 2),
        isWaiting
            ? loc.play_challenged(challenge.opponent.nickname)
            : challenge.status == ChallengeStatus.finished
            ? null
            : loc.challenges_versus(challenge.opponent.nickname),
        loc.challengeStatus(challenge, now),
        challenge.status == ChallengeStatus.finished ||
                challenge.status == ChallengeStatus.accepted &&
                    !challenge.canTipAt(now)
            ? loc.challengeScore(challenge)
            : null,
        news.contains(challenge.id),
      ),
      MachineGame(:final round, :final isWeekly) => (
        myAvatar,
        const RobotPicture(height: _pictureSize),
        round.result != null
            ? null
            : isWeekly
            ? loc.play_machine_week
            : loc.machine_versus,
        loc.machineStatus(round, now),
        round.isOpenAt(now) ? null : loc.machineScore(round),
        false,
      ),
      TeamGame(:final match) => (
        TeamCrest(
          ref.watch(teamProvider).valueOrNull?.crest,
          size: _pictureSize,
          isOnCard: true,
        ),
        TeamCrest(match.opponentCrest, size: _pictureSize, isOnCard: true),
        loc.teams_match,
        loc.teamStatus(match, now),
        match.isOpenAt(now) ? null : loc.teamScore(match),
        false,
      ),
      CupGame(:final cup) => (
        myAvatar,
        TrophyPicture(cup.trophy, height: _pictureSize),
        cup.name,
        loc.cupStatus(cup, now),
        null,
        false,
      ),
      PenaltyGame(:final duel) => (
        myAvatar,
        switch (duel.opponent) {
          null => const RobotPicture(height: _pictureSize),
          final opponent => ProfileAvatar(
            profile: opponent,
            radius: _pictureSize / 2,
          ),
        },
        duel.status == PenaltyStatus.finished
            ? null
            : duel.opponent == null
            ? loc.machine_versus
            : isWaiting && duel.status == PenaltyStatus.invited
            ? loc.penalty_invited(duel.opponent!.nickname)
            : loc.challenges_versus(duel.opponent!.nickname),
        loc.penaltyStatus(duel, now),
        duel.status == PenaltyStatus.finished
            ? loc.penalty_score(
                duel.kicks.where((kick) => kick.isMine && kick.isGoal).length,
                duel.kicks.where((kick) => !kick.isMine && kick.isGoal).length,
              )
            : null,
        penaltyNews.contains(duel.id),
      ),
      MoreLessPlayGame(:final game) => (
        myAvatar,
        game.others.length > 1
            ? _More(game: game, size: _pictureSize)
            : switch (game.others.firstOrNull?.profile) {
                null => const RobotPicture(height: _pictureSize),
                final opponent => ProfileAvatar(
                  profile: opponent,
                  radius: _pictureSize / 2,
                ),
              },
        game.status == MoreLessStatus.finished
            ? null
            : game.isMachine
            ? loc.machine_versus
            : isWaiting && game.me.status == MoreLessPlayerStatus.invited
            ? loc.more_less_invited(
                game.others.firstOrNull?.profile?.nickname ??
                    loc.more_less_somebody,
              )
            : game.others.length > 1
            ? loc.more_less_versus_group(game.others.length)
            : loc.challenges_versus(
                game.others.firstOrNull?.profile?.nickname ??
                    loc.more_less_somebody,
              ),
        loc.moreLessStatus(game, now),
        game.status == MoreLessStatus.finished && game.others.length == 1
            ? loc.penalty_score(
                game.goalsOf(game.me.seat, game.answered) ?? 0,
                game.goalsOf(game.others.single.seat, game.answered) ?? 0,
              )
            : null,
        moreLessNews.contains(game.id),
      ),
      FootballQuizPlayGame(:final game) => (
        myAvatar,
        game.isMachine
            ? const RobotPicture(height: _pictureSize)
            : const Icon(Icons.question_mark_rounded, size: _pictureSize),
        game.isMachine
            ? (game.isFinished ? null : loc.machine_versus)
            : loc.football_quiz_title,
        loc.footballQuizStatus(game),
        game.me.score == null
            ? null
            : game.isMachine && game.machinePlayer?.score != null
            ? loc.penalty_score(game.me.score!, game.machinePlayer!.score!)
            : loc.football_quiz_score(game.me.score!, game.totalQuestions),
        footballQuizNews.contains(game.id),
      ),
      CardPlayGame(:final battle) => (
        myAvatar,
        switch (battle.opponent) {
          null => const RobotPicture(height: _pictureSize),
          final opponent => ProfileAvatar(
            profile: opponent,
            radius: _pictureSize / 2,
          ),
        },
        battle.status == CardBattleStatus.finished
            ? null
            : battle.opponent == null
            ? loc.machine_versus
            : battle.isInvitation
            ? loc.card_battle_invited(battle.opponent!.nickname)
            : loc.challenges_versus(battle.opponent!.nickname),
        loc.cardStatus(battle, now),
        battle.roundsOver > 0
            ? loc.penalty_score(
                battle.pointsOf(CardRoundWinner.me, battle.roundsOver),
                battle.pointsOf(CardRoundWinner.other, battle.roundsOver),
              )
            : null,
        cardNews.contains(battle.id),
      ),
    };
    final colors = switch (game.kind) {
      GameKind.challenge => skin.style.friendScene,
      GameKind.machine => skin.style.machineScene,
      GameKind.team ||
      GameKind.cup ||
      GameKind.footballQuiz => skin.style.cupScene,
      GameKind.penalty => skin.style.penaltyScene,
      GameKind.moreLess => skin.style.moreScene,
      GameKind.cardBattle => skin.style.lessScene,
    };
    void open() => _open(context, isWaiting: isWaiting);
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (score != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(score, style: textTheme.titleLarge),
          ),
        Text(
          title ?? status,
          textAlign: TextAlign.center,
          style: score == null ? textTheme.titleMedium : textTheme.titleSmall,
        ),
        if (title != null)
          Text(
            isWaiting &&
                    game.kind != GameKind.penalty &&
                    game.kind != GameKind.moreLess &&
                    game.kind != GameKind.cardBattle
                ? _sentence(loc.timeLeft(game.closesAt.difference(now)))
                : status,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
      ],
    );
    final left = _side(mine);
    final right = Badge(isLabelVisible: isNew, child: _side(theirs));
    return Card(
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(
        colors.ground.withValues(alpha: tint),
        skin.palette.card,
      ),
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (isNarrow) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 14,
                  children: [left, right],
                ),
                text,
              ] else
                Row(
                  spacing: 10,
                  children: [
                    left,
                    Expanded(child: text),
                    right,
                  ],
                ),
              if (isWaiting)
                FilledButton(
                  onPressed: open,
                  child: Text(switch (game.kind) {
                    GameKind.penalty => loc.penalty_shoot,
                    GameKind.moreLess => loc.more_less_play,
                    GameKind.cardBattle => loc.card_battle_play,
                    GameKind.footballQuiz => loc.more_less_play,
                    _ => loc.play_tip,
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _side(Widget picture) => SizedBox.square(
    dimension: _pictureSize,
    child: Center(child: picture),
  );

  /// The labels of the time left are made for the end of a line.
  static String _sentence(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  void _open(BuildContext context, {required bool isWaiting}) {
    switch (game) {
      case ChallengeGame(:final challenge):
        context.pushNamed(
          'challenge',
          pathParameters: {'challengeId': challenge.id},
        );
      case MachineGame(isWeekly: true):
        context.pushNamed('machine');
      case MachineGame(:final round):
        context.pushNamed('machineGame', pathParameters: {'gameId': round.id});
      case TeamGame():
        context.pushNamed(isWaiting ? 'teamTips' : 'team');
      case CupGame(:final cup):
        final round = cup.waitingRoundAt(now);
        context.pushNamed(
          round == null ? 'cup' : 'cupRound',
          pathParameters: {'cupId': cup.id, 'roundId': ?round?.id},
        );
      case PenaltyGame(:final duel):
        context.pushNamed('penaltyDuel', pathParameters: {'duelId': duel.id});
      case MoreLessPlayGame(:final game):
        context.pushNamed('moreLessGame', pathParameters: {'gameId': game.id});
      case FootballQuizPlayGame(:final game):
        context.pushNamed(
          'footballQuizGame',
          pathParameters: {'gameId': game.id},
        );
      case CardPlayGame(:final battle):
        context.pushNamed(
          'cardBattleGame',
          pathParameters: {'battleId': battle.id},
        );
    }
  }
}

/// Two of several opponents.
class _More extends StatelessWidget {
  const _More({required this.game, required this.size});

  final MoreLessGame game;
  final double size;

  @override
  Widget build(BuildContext context) {
    final friends = [for (final other in game.others) ?other.profile];
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          for (final (index, friend) in friends.take(2).indexed)
            Align(
              alignment: index == 0 ? Alignment.topLeft : Alignment.bottomRight,
              child: ProfileAvatar(profile: friend, radius: size * 0.32),
            ),
        ],
      ),
    );
  }
}
