/// What a place in the table is worth at the end of the season.
enum TableZone { promotion, relegation }

class TableEntry {
  const TableEntry({
    required this.group,
    required this.rank,
    required this.club,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.points,
    required this.zone,
  });

  factory TableEntry.fromMap(Map<String, dynamic> map) => TableEntry(
    group: map['group'] as String?,
    rank: map['rank'] as int,
    club: map['club'] as String,
    played: map['played'] as int,
    won: map['won'] as int,
    drawn: map['drawn'] as int,
    lost: map['lost'] as int,
    goalsFor: map['goals_for'] as int,
    goalsAgainst: map['goals_against'] as int,
    points: map['points'] as int,
    zone: TableZone.values.asNameMap()[map['zone']],
  );

  final String? group;
  final int rank;
  final String club;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final int points;
  final TableZone? zone;

  int get goalDifference => goalsFor - goalsAgainst;
}

class Scorer {
  const Scorer({
    required this.player,
    required this.club,
    required this.goals,
    required this.assists,
  });

  factory Scorer.fromMap(Map<String, dynamic> map) => Scorer(
    player: map['player'] as String,
    club: map['club'] as String,
    goals: map['goals'] as int,
    assists: map['assists'] as int,
  );

  final String player;
  final String club;
  final int goals;
  final int assists;
}

/// Standings and top scorers of a league in the current season.
class LeagueTable {
  const LeagueTable({
    required this.leagueName,
    required this.syncedAt,
    required this.entries,
    required this.scorers,
  });

  /// Parses the answer of the `get_league_table` database function.
  factory LeagueTable.fromMap(Map<String, dynamic> map) {
    List<Map<String, dynamic>> rows(String key) =>
        (map[key] as List<dynamic>).cast<Map<String, dynamic>>();

    return LeagueTable(
      leagueName: map['league_name'] as String,
      syncedAt: DateTime.parse(map['synced_at'] as String),
      entries: rows('standings').map(TableEntry.fromMap).toList(),
      scorers: rows('scorers').map(Scorer.fromMap).toList(),
    );
  }

  final String leagueName;
  final DateTime syncedAt;
  final List<TableEntry> entries;
  final List<Scorer> scorers;

  /// The entries by group, in the order of the source. Most leagues have one.
  Map<String?, List<TableEntry>> get groups {
    final groups = <String?, List<TableEntry>>{};
    for (final entry in entries) {
      (groups[entry.group] ??= []).add(entry);
    }
    return groups;
  }
}
