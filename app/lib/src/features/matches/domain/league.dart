class League {
  const League({
    required this.id,
    required this.name,
    this.countryCode,
    required this.sortOrder,
    this.isFeatured = false,
    this.isReserve = false,
  });

  /// Parses a row of the `list_leagues` database function.
  factory League.fromMap(Map<String, dynamic> map) => League(
    id: map['league_id'] as int,
    name: map['name'] as String,
    countryCode: map['country_code'] as String?,
    sortOrder: map['sort_order'] as int,
    isFeatured: map['is_featured'] as bool,
    isReserve: map['is_reserve'] as bool? ?? false,
  );

  final int id;
  final String name;

  /// Such as `HU` or `GB-ENG`, `EU` for the European cups.
  final String? countryCode;
  final int sortOrder;

  /// Own league of those who have not chosen any.
  final bool isFeatured;

  /// Only fills days with few matches, so it comes and goes and cannot be an own
  /// league.
  final bool isReserve;
}
