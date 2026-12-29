import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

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
