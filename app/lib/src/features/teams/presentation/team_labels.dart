import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/events/domain/user_event.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

import '../domain/team_challenge.dart';
import '../domain/team_match.dart';
import '../domain/team_message.dart';

extension TeamLabels on AppLocalizations {
  String teamOpponent(TeamMatchScore match) =>
      _opponent(match.opponentKind, match.opponentName);

  String _opponent(TeamOpponentKind kind, String? name) => switch (kind) {
    TeamOpponentKind.team => name ?? teams_opponent_ended,
    TeamOpponentKind.field => teams_opponent_field,
    TeamOpponentKind.favourites => teams_opponent_favourites,
  };

  String teamScore(TeamMatchScore match) =>
      challenges_score(odds(match.myPoints), odds(match.theirPoints));

  /// How a match that is over ended.
  String teamResult(TeamMatchScore match) => switch (match.result) {
    TeamResult.won => teams_status_won,
    TeamResult.lost => teams_status_lost,
    TeamResult.draw || null => teams_status_draw,
  };

  /// How the match stands for the user.
  String teamStatus(TeamMatch match, DateTime now) => switch (match.result) {
    TeamResult.won =>
      match.iTipped && match.winXp > 0
          ? teams_status_won_xp(match.winXp)
          : teams_status_won,
    TeamResult.lost => teams_status_lost,
    TeamResult.draw => teams_status_draw,
    null when !match.isOpenAt(now) => teams_status_running(match.undecided),
    null when !match.canTip => teams_status_next_round,
    null when match.iTipped => teams_status_tipped(dateTime(match.closesAt)),
    null => teams_status_open(dateTime(match.closesAt)),
  };

  /// Something that happened to the team, for the chat.
  String teamNews(TeamChatEntry entry) => switch (entry) {
    TeamMessage(:final content) => content ?? teams_chat_deleted,
    TeamMemberNews(:final nickname, :final hasJoined) =>
      hasJoined
          ? teams_chat_joined(nickname ?? teams_hidden_member)
          : teams_chat_left(nickname ?? teams_hidden_member),
    TeamMatchNews(result: null) => teams_chat_round(
      _opponent(entry.opponentKind, entry.opponentName),
    ),
    TeamMatchNews(:final result?) => teams_chat_result(
      challenges_score(odds(entry.myPoints), odds(entry.theirPoints)),
      switch (result) {
        TeamResult.won => teams_status_won,
        TeamResult.lost => teams_status_lost,
        TeamResult.draw => teams_status_draw,
      },
    ),
    TeamChallengeNews(:final step, :final nickname, :final teamName) =>
      _challengeNews(
        step,
        nickname ?? teams_hidden_member,
        teamName ?? teams_opponent_ended,
      ),
    TeamFixtureNews(isVoid: true) => teams_chat_fixture_void(
      entry.homeTeam,
      entry.awayTeam,
    ),
    TeamFixtureNews(:final hits) => [
      teams_chat_fixture(
        entry.homeTeam,
        entry.awayTeam,
        '${entry.homeGoals ?? '?'}–${entry.awayGoals ?? '?'}',
      ),
      hits.isEmpty ? teams_chat_no_hits : teams_chat_hits(hits.join(', ')),
    ].join('\n'),
  };

  String _challengeNews(TeamChallengeStep step, String name, String team) =>
      switch (step) {
        TeamChallengeStep.sent => teams_chat_challenge_sent(name, team),
        TeamChallengeStep.received => teams_chat_challenge_received(team),
        TeamChallengeStep.accepted => teams_chat_challenge_accepted(name, team),
        TeamChallengeStep.declined => teams_chat_challenge_declined(name, team),
        TeamChallengeStep.agreed => teams_chat_challenge_agreed(team),
      };

  /// The text of an event about the user's team.
  String teamEvent(UserEvent event) => event_team_body(
    event.code ?? '',
    '${event.amount ?? 0}',
    event.payload?['opponent_name']?.toString() ?? teams_opponent_ended,
  );

  /// The size and the results of another team.
  String rivalInfo(RivalTeam team) => [
    teams_rival_size(team.memberCount),
    team.hasPlayed
        ? '${team.won} $teams_letter_won, ${team.draw} $teams_letter_draw, '
              '${team.lost} $teams_letter_lost'
        : teams_rival_new,
  ].join(' · ');

  /// Why a team was not challenged, or an answer did not count.
  String challengeRefusal(String reason, {required int minMembers}) =>
      switch (reason) {
        'too_small' => teams_rival_too_small(minMembers),
        'has_opponent' => teams_rival_has_opponent,
        'unavailable' => teams_rival_unavailable,
        'limit' => teams_rival_full,
        'invalid' => teams_rival_gone,
        _ => unknown_error_try_again,
      };

  String teamRefusal(String reason) => switch (reason) {
    'invalid_name' => teams_error_name,
    'in_team' => teams_error_in_team,
    'rate_limited' => teams_error_rate_limited,
    'closed' => teams_error_closed,
    'next_round' => teams_status_next_round,
    'full' => teams_error_full,
    'invalid' => invites_invalid,
    _ => unknown_error_try_again,
  };

  String teamResultLetter(TeamResult result) => switch (result) {
    TeamResult.won => teams_letter_won,
    TeamResult.lost => teams_letter_lost,
    TeamResult.draw => teams_letter_draw,
  };
}
