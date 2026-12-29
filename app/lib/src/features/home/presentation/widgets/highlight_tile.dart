import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/home_highlight.dart';

/// One fact or thing to do on the profile card. A tap opens what it is about.
class HighlightTile extends StatelessWidget {
  const HighlightTile(this.highlight, {super.key});

  final HomeHighlight highlight;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (figure, label) = _texts(AppLocalizations.of(context)!);
    return Material(
      color: skin.palette.raised,
      borderRadius: skin.controlRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            children: [
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(24),
                child: figure == null
                    ? Icon(_icon, size: 24, color: skin.palette.link)
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(figure, style: textTheme.titleMedium),
                      ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: skin.palette.muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The big figure, null where an icon is shown, and the words below it.
  (String?, String) _texts(AppLocalizations loc) {
    final count = highlight.value.toInt();
    final number = loc.number(count);
    return switch (highlight.kind) {
      HighlightKind.challengesWaiting => (number, loc.highlight_waiting(count)),
      HighlightKind.teamScore => (
        loc.highlight_score(
          loc.odds(highlight.value.toDouble()),
          loc.odds(highlight.other.toDouble()),
        ),
        loc.highlight_team_score,
      ),
      HighlightKind.challengesRunning => (number, loc.highlight_running(count)),
      HighlightKind.openTips => (number, loc.highlight_open_tips(count)),
      HighlightKind.challengeWon => (null, loc.highlight_challenge_won),
      HighlightKind.teamWon => (null, loc.highlight_team_won),
      HighlightKind.machineWon => (null, loc.highlight_machine_won),
      HighlightKind.badgeEarned => (null, loc.highlight_badge_earned),
      HighlightKind.ticketWon => (
        loc.highlight_won(number),
        loc.highlight_ticket_won,
      ),
      HighlightKind.hitStreak => (number, loc.highlight_hit_streak),
      HighlightKind.questionStreak => (number, loc.highlight_question_streak),
      HighlightKind.badgeNear => (
        loc.highlight_missing(number),
        loc.highlight_badge_near,
      ),
      HighlightKind.levelNear => (
        loc.highlight_xp(number),
        loc.highlight_level_near(highlight.other.toInt()),
      ),
      HighlightKind.bestOdds => (
        loc.odds(highlight.value.toDouble()),
        loc.highlight_best_odds,
      ),
      HighlightKind.hits => (number, loc.highlight_hits(count)),
      HighlightKind.challengeWins => (
        number,
        loc.highlight_challenge_wins(count),
      ),
      HighlightKind.machineWins => (number, loc.highlight_machine_wins(count)),
      HighlightKind.badges => (number, loc.highlight_badges(count)),
      HighlightKind.doMachine => (null, loc.highlight_do_machine),
      HighlightKind.doFriend => (null, loc.highlight_do_friend),
      HighlightKind.doChallenge => (null, loc.highlight_do_challenge),
      HighlightKind.doTip => (null, loc.highlight_do_tip),
      HighlightKind.doTask => (null, loc.highlight_do_task),
    };
  }

  IconData get _icon => switch (highlight.kind) {
    HighlightKind.badgeEarned => Icons.workspace_premium,
    HighlightKind.doMachine => Icons.smart_toy_outlined,
    HighlightKind.doFriend => Icons.person_add_alt,
    HighlightKind.doChallenge => Icons.sports_kabaddi,
    HighlightKind.doTip => Icons.sports_soccer,
    HighlightKind.doTask => Icons.task_alt,
    _ => Icons.emoji_events,
  };

  void _open(BuildContext context) {
    final id = highlight.id;
    switch (highlight.kind) {
      case HighlightKind.challengeWon when id != null:
        context.pushNamed('challenge', pathParameters: {'challengeId': id});
      case HighlightKind.challengesWaiting ||
          HighlightKind.challengesRunning ||
          HighlightKind.challengeWon ||
          HighlightKind.challengeWins:
        context.pushNamed('challenges');
      case HighlightKind.teamScore || HighlightKind.teamWon:
        context.pushNamed('team');
      case HighlightKind.openTips:
        switch (highlight.code) {
          case 'team':
            context.pushNamed('team');
          case 'machine':
            context.pushNamed('machine');
          default:
            context.go('/bets');
        }
      case HighlightKind.machineWon ||
          HighlightKind.machineWins ||
          HighlightKind.doMachine:
        context.pushNamed('machine');
      case HighlightKind.ticketWon when id != null:
        context.go('/bets/$id');
      case HighlightKind.ticketWon:
        context.go('/bets');
      case HighlightKind.levelNear ||
          HighlightKind.questionStreak ||
          HighlightKind.doTask:
        context.pushNamed('tasks');
      case HighlightKind.badgeEarned ||
          HighlightKind.badgeNear ||
          HighlightKind.badges ||
          HighlightKind.hitStreak ||
          HighlightKind.hits ||
          HighlightKind.bestOdds:
        context.go('/profile');
      case HighlightKind.doFriend:
        context.pushNamed('inviteFriends');
      case HighlightKind.doChallenge:
        context.pushNamed('newChallenge');
      case HighlightKind.doTip:
        context.go('/matches');
    }
  }
}
