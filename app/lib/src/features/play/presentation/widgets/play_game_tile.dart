import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/challenges/presentation/challenge_labels.dart';
import 'package:tipsterino/src/features/cups/presentation/cup_labels.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/trophy_picture.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/machine/presentation/machine_labels.dart';
import 'package:tipsterino/src/features/notifications/notifications.dart';
import 'package:tipsterino/src/features/teams/presentation/team_labels.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/play_game.dart';

/// A game in a list. Tapping it opens the tips while they are missing, the
/// details otherwise.
class PlayGameTile extends ConsumerWidget {
  const PlayGameTile({super.key, required this.game, required this.now});

  final PlayGame game;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final news = ref.watch(newsProvider.select((news) => news.challengeIds));
    final isWaiting = game.isWaitingAt(now);
    final (icon, title, status, score, isNew) = switch (game) {
      ChallengeGame(:final challenge) => (
        ProfileAvatar(profile: challenge.opponent),
        loc.challenges_versus(challenge.opponent.nickname),
        loc.challengeStatus(challenge, now),
        challenge.status == ChallengeStatus.finished ||
                challenge.status == ChallengeStatus.accepted &&
                    !challenge.canTipAt(now)
            ? loc.challengeScore(challenge)
            : null,
        news.contains(challenge.id),
      ),
      MachineGame(:final round, :final isWeekly) => (
        const Icon(Icons.smart_toy_outlined),
        isWeekly ? loc.play_machine_week : loc.machine_versus,
        loc.machineStatus(round, now),
        round.isOpenAt(now) ? null : loc.machineScore(round),
        false,
      ),
      TeamGame(:final match) => (
        const Icon(Icons.groups),
        loc.teams_match,
        loc.teamStatus(match, now),
        match.isOpenAt(now) ? null : loc.teamScore(match),
        false,
      ),
      CupGame(:final cup) => (
        TrophyPicture(cup.trophy, height: 40),
        cup.name,
        loc.cupStatus(cup, now),
        null,
        false,
      ),
    };
    final deadline = loc.challenges_deadline(loc.dateTime(game.closesAt));
    void open() => _open(context, isWaiting: isWaiting);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: open,
        leading: Badge(isLabelVisible: isNew, child: icon),
        title: Text(title),
        subtitle: Text(
          !isWaiting
              ? status
              : game is ChallengeGame
              ? '$status\n$deadline'
              : deadline,
          style: isWaiting
              ? textTheme.titleSmall?.copyWith(
                  color: AppSkin.of(context).palette.link,
                )
              : null,
        ),
        trailing: isWaiting
            ? FilledButton(onPressed: open, child: Text(loc.play_tip))
            : score == null
            ? const Icon(Icons.chevron_right)
            : Text(score, style: textTheme.titleMedium),
      ),
    );
  }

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
    }
  }
}
