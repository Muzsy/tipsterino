import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/shared/text/hungarian_article.dart';

import '../domain/more_less_game.dart';

extension MoreLessLabels on AppLocalizations {
  String moreLessName(MoreLessPlayer player) => player.isMe
      ? more_less_you
      : player.isMachine
      ? penalty_machine
      : player.profile?.nickname ?? more_less_somebody;

  /// Players have no article.
  String _withArticle(
    MoreLessTopic topic,
    String name, {
    bool isFirst = false,
  }) => localeName == 'hu' && !topic.isAboutPlayers
      ? withHungarianArticle(name, isFirst: isFirst)
      : name;

  String moreLessSeason(MoreLessGame game) =>
      more_less_season('${game.isPrevious}');

  String moreLessQuestion(MoreLessGame game, MoreLessQuestion question) {
    final topic = question.round.topic;
    return more_less_ask(
      topic.code,
      moreLessSeason(game),
      _withArticle(topic, question.second.name),
    );
  }

  /// The numbers of both sides, null while the second one is a secret.
  String? moreLessValues(MoreLessQuestion question) {
    final MoreLessQuestion(:first, :second, :round) = question;
    final (value, secondValue) = (first.value, second.value);
    if (value == null || secondValue == null) return null;
    return more_less_values(
      _withArticle(round.topic, second.name, isFirst: true),
      secondValue,
      _withArticle(round.topic, first.name),
      value,
    );
  }

  /// What the others said, from the side of the user.
  String moreLessOthers(MoreLessGame game, int turn) {
    final others = game.others;
    final answers = [
      for (final other in others)
        if (game.answerOf(other.seat, turn) case final answer?) (other, answer),
    ];
    if (answers.isEmpty) {
      return others.length == 1
          ? more_less_later(moreLessName(others.single))
          : more_less_later_all;
    }
    final right = answers.where((answer) => answer.$2.isRight).length;
    if (others.length == 1) {
      final (other, answer) = answers.single;
      if (other.isMachine) {
        final lines = answer.isRight
            ? [
                more_less_robot_right_1,
                more_less_robot_right_2,
                more_less_robot_right_3,
              ]
            : [
                more_less_robot_wrong_1,
                more_less_robot_wrong_2,
                more_less_robot_wrong_3,
              ];
        return lines[turn % lines.length];
      }
      return more_less_said(
        answer.choice?.name ?? 'none',
        moreLessName(other),
        '${answer.isRight}',
      );
    }
    final isMine = game.answerOf(game.me.seat, turn)?.isRight ?? false;
    // Only when nobody is left to play it later.
    if (right == others.length) return more_less_all_right;
    if (right > 0) return more_less_some_right(right);
    return isMine ? more_less_only_you : more_less_nobody;
  }

  /// Names the opponent when there is only one, so nothing else has to.
  String moreLessResult(MoreLessGame game) {
    final others = game.others;
    if (others.length == 1) {
      final name = moreLessName(others.single);
      return switch ((game.result, others.single.isMachine)) {
        (ChallengeResult.won, true) => machine_status_won,
        (ChallengeResult.lost, true) => machine_status_lost,
        (_, true) => machine_status_draw,
        (ChallengeResult.won, _) => challenges_result_won(name),
        (ChallengeResult.lost, _) => challenges_result_lost(name),
        _ => challenges_result_draw(name),
      };
    }
    final first = others.where((other) => other.place == 1);
    if (game.me.place == 1 && game.result == ChallengeResult.won) {
      return first.isEmpty ? more_less_won_group : more_less_won_shared;
    }
    return first.isEmpty
        ? more_less_have_goals(0)
        : more_less_place(
            game.me.place ?? 1,
            [for (final player in first) moreLessName(player)].join(', '),
          );
  }

  /// How it stands, in the lists of the games.
  String moreLessStatus(MoreLessGame game, DateTime now) {
    if (game.status == MoreLessStatus.finished) return moreLessResult(game);
    if (game.isWaitingAt(now)) {
      return game.me.status == MoreLessPlayerStatus.playing
          ? more_less_status_open
          : more_less_status_waiting(timeLeft(game.expiresAt.difference(now)));
    }
    if (game.isMachine) return more_less_status_open;
    return game.status == MoreLessStatus.lobby
        ? more_less_status_lobby
        : more_less_status_sent;
  }

  /// [nameOf] finds the friend the server names.
  String moreLessRefusal(
    MoreLessRefused refusal, {
    String? Function(String friendId)? nameOf,
  }) {
    final friendId = refusal.friendId;
    final name =
        (friendId == null ? null : nameOf?.call(friendId)) ??
        more_less_somebody;
    return switch (refusal) {
      MoreLessRefused(reason: 'too_many_games', :final limit?) =>
        more_less_error_limit(limit),
      MoreLessRefused(reason: 'no_data') => more_less_no_data,
      MoreLessRefused(reason: 'already_open') => more_less_error_open(name),
      MoreLessRefused(reason: 'declined_today') => more_less_error_declined(
        name,
      ),
      MoreLessRefused(reason: 'not_friends') => challenges_error_not_friends,
      MoreLessRefused(reason: 'not_found' || 'closed') => more_less_not_found,
      _ => unknown_error_try_again,
    };
  }
}
