/// A league on the admin page, also when it is switched off.
class StaffLeague {
  const StaffLeague({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.isEnabled,
    required this.matches,
    required this.withOdds,
  });

  factory StaffLeague.fromMap(Map<String, dynamic> map) => StaffLeague(
    id: map['id'] as int,
    name: map['name'] as String,
    countryCode: map['country_code'] as String?,
    isEnabled: map['is_enabled'] as bool,
    matches: map['matches'] as int,
    withOdds: map['with_odds'] as int,
  );

  final int id;
  final String name;
  final String? countryCode;
  final bool isEnabled;

  /// Of the coming 7 days.
  final int matches;
  final int withOdds;
}
