import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

import 'team.dart';
import 'team_match.dart';

/// An entry of the team chat. See docs/core_logic/teams.md.
sealed class TeamChatEntry {
  const TeamChatEntry({required this.seq, required this.createdAt});

  /// Null for a kind that a newer server added.
  static TeamChatEntry? fromMap(Map<String, dynamic> map) {
    final seq = map['seq'] as int;
    final createdAt = DateTime.parse(map['created_at'] as String);
    final data = map['data'] as Map<String, dynamic>?;
    switch (map['kind']) {
      case 'user':
        return TeamMessage(
          seq: seq,
          createdAt: createdAt,
          id: map['id'] as String,
          sender: teamProfileFromMap(map),
          isMine: map['is_me'] as bool,
          content: map['content'] as String?,
          readBy: map['read_by'] as int?,
        );
      case 'joined' || 'left':
        return TeamMemberNews(
          seq: seq,
          createdAt: createdAt,
          nickname: map['nickname'] as String?,
          hasJoined: map['kind'] == 'joined',
        );
      case final String kind when kind.startsWith('challenge_'):
        final step = TeamChallengeStep.values
            .where((it) => kind == 'challenge_${it.name}')
            .firstOrNull;
        if (step == null) return null;
        return TeamChallengeNews(
          seq: seq,
          createdAt: createdAt,
          step: step,
          nickname: map['nickname'] as String?,
          teamName: data?['team_name'] as String?,
        );
      case 'round' || 'result':
        final result = data?['result'] as String?;
        return TeamMatchNews(
          seq: seq,
          createdAt: createdAt,
          opponentKind: TeamOpponentKind.parse(
            data?['opponent_kind'] as String?,
          ),
          opponentName: data?['opponent_name'] as String?,
          result: map['kind'] == 'round' || result == null
              ? null
              : TeamResult.values.byName(result),
          myPoints: (data?['my_points'] as num?)?.toDouble() ?? 0,
          theirPoints: (data?['their_points'] as num?)?.toDouble() ?? 0,
        );
      case 'match' when data != null:
        return TeamFixtureNews(
          seq: seq,
          createdAt: createdAt,
          homeTeam: data['home_team'] as String,
          awayTeam: data['away_team'] as String,
          homeGoals: data['home_goals'] as int?,
          awayGoals: data['away_goals'] as int?,
          isVoid: data['result'] == 'void',
          hits: (data['hits'] as List<dynamic>).cast<String>(),
        );
    }
    return null;
  }

  /// Order in the chat.
  final int seq;
  final DateTime createdAt;
}

class TeamMessage extends TeamChatEntry {
  const TeamMessage({
    required super.seq,
    required super.createdAt,
    required this.id,
    required this.sender,
    required this.isMine,
    required this.content,
    this.readBy,
  });

  final String id;
  final FriendProfile? sender;
  final bool isMine;

  /// Null after the captain deleted it.
  final String? content;

  /// How many of the others have read it. Null unless [isMine].
  final int? readBy;
}

class TeamMemberNews extends TeamChatEntry {
  const TeamMemberNews({
    required super.seq,
    required super.createdAt,
    required this.nickname,
    required this.hasJoined,
  });

  final String? nickname;

  /// Otherwise they left.
  final bool hasJoined;
}

/// The names are those of the server. [sent], [accepted] and [declined] were done
/// by a member, the others by the other team.
enum TeamChallengeStep { sent, received, accepted, declined, agreed }

/// About the choice of the next opponent.
class TeamChallengeNews extends TeamChatEntry {
  const TeamChallengeNews({
    required super.seq,
    required super.createdAt,
    required this.step,
    required this.nickname,
    required this.teamName,
  });

  final TeamChallengeStep step;

  /// Of the member who did it.
  final String? nickname;

  /// Of the other team, null once it ended.
  final String? teamName;
}

/// The weekly match started, or ended when there is a [result].
class TeamMatchNews extends TeamChatEntry {
  const TeamMatchNews({
    required super.seq,
    required super.createdAt,
    required this.opponentKind,
    required this.opponentName,
    required this.result,
    required this.myPoints,
    required this.theirPoints,
  });

  final TeamOpponentKind opponentKind;
  final String? opponentName;
  final TeamResult? result;
  final double myPoints;
  final double theirPoints;
}

/// A football match of the week is decided.
class TeamFixtureNews extends TeamChatEntry {
  const TeamFixtureNews({
    required super.seq,
    required super.createdAt,
    required this.homeTeam,
    required this.awayTeam,
    required this.homeGoals,
    required this.awayGoals,
    required this.isVoid,
    required this.hits,
  });

  final String homeTeam;
  final String awayTeam;
  final int? homeGoals;
  final int? awayGoals;
  final bool isVoid;

  /// Who tipped it right.
  final List<String> hits;
}
