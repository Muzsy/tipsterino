/// What a league is used for. The names are those of the server.
enum LeagueState {
  on,

  /// Fills the days with few matches.
  reserve,
  off,
}

/// A league on the admin page, also when it is switched off.
class StaffLeague {
  const StaffLeague({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.state,
    required this.matches,
    required this.withOdds,
  });

  factory StaffLeague.fromMap(Map<String, dynamic> map) => StaffLeague(
    id: map['id'] as int,
    name: map['name'] as String,
    countryCode: map['country_code'] as String?,
    state: map['is_enabled'] != true
        ? LeagueState.off
        : map['is_reserve'] == true
        ? LeagueState.reserve
        : LeagueState.on,
    matches: map['matches'] as int,
    withOdds: map['with_odds'] as int,
  );

  final int id;
  final String name;
  final String? countryCode;
  final LeagueState state;

  /// Of the coming 7 days.
  final int matches;
  final int withOdds;
}
