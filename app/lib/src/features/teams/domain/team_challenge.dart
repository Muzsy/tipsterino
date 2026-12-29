import 'package:tipsterino/src/features/shop/domain/shop.dart';

/// Another team as strangers may see it. See docs/core_logic/teams.md.
class RivalTeam {
  RivalTeam.fromMap(Map<String, dynamic> map)
    : id = map['team_id'] as String,
      name = map['name'] as String,
      crest = ShopProduct.tryParse(map['crest']),
      memberCount = map['member_count'] as int,
      won = map['won'] as int,
      draw = map['draw'] as int,
      lost = map['lost'] as int;

  final String id;
  final String name;

  /// Null for the plain one.
  final ShopProduct? crest;
  final int memberCount;
  final int won;
  final int draw;
  final int lost;

  bool get hasPlayed => won + draw + lost > 0;
}

class ChallengeableTeam {
  ChallengeableTeam.fromMap(Map<String, dynamic> map)
    : team = RivalTeam.fromMap(map),
      isChallenged = map['is_challenged'] as bool;

  final RivalTeam team;

  /// By the user's team, without an answer yet.
  final bool isChallenged;
}

/// Where the user's team stands with its next opponent.
class TeamChallenges {
  TeamChallenges.fromMap(Map<String, dynamic> map)
    : isListed = map['is_listed'] as bool,
      isBigEnough = map['is_big_enough'] as bool,
      minMembers = map['min_members'] as int,
      maxOpen = map['max_open'] as int,
      opensAt = switch (map['opens_at']) {
        final String time => DateTime.parse(time),
        _ => null,
      },
      opponent = switch (map['opponent']) {
        final Map<String, dynamic> team => RivalTeam.fromMap(team),
        _ => null,
      },
      received = [
        for (final row in map['received'] as List<dynamic>)
          (
            id: (row as Map<String, dynamic>)['id'] as String,
            team: RivalTeam.fromMap(row),
          ),
      ];

  /// Whether other teams see it on their list.
  final bool isListed;
  final bool isBigEnough;
  final int minMembers;

  /// How many challenges can wait for an answer.
  final int maxOpen;

  /// When the next match starts. Null when it only waits for the games.
  final DateTime? opensAt;

  /// Agreed for the next match.
  final RivalTeam? opponent;

  /// The challenges that wait for an answer, oldest first.
  final List<({String id, RivalTeam team})> received;
}
