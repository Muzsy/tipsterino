import 'match.dart';

/// Day and league the user narrowed the match list to. Null means all.
class MatchesFilter {
  const MatchesFilter({this.day, this.leagueId});

  /// Local calendar day.
  final DateTime? day;
  final int? leagueId;

  bool get isActive => day != null || leagueId != null;

  bool matches(Match match) =>
      (day == null || match.localDay == day) &&
      (leagueId == null || match.leagueId == leagueId);

  @override
  bool operator ==(Object other) =>
      other is MatchesFilter && other.day == day && other.leagueId == leagueId;

  @override
  int get hashCode => Object.hash(day, leagueId);
}
