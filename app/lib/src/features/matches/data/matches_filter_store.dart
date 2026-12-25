import 'package:shared_preferences/shared_preferences.dart';

import '../domain/matches_filter.dart';

/// Keeps the match list filter on the device.
class MatchesFilterStore {
  const MatchesFilterStore();

  static const _dayKey = 'matches_filter_day';
  static const _leagueKey = 'matches_filter_league';

  Future<MatchesFilter> load() async {
    final prefs = await SharedPreferences.getInstance();
    final day = prefs.getString(_dayKey);
    return MatchesFilter(
      day: day == null ? null : DateTime.tryParse(day),
      leagueId: prefs.getInt(_leagueKey),
    );
  }

  Future<void> save(MatchesFilter filter) async {
    final prefs = await SharedPreferences.getInstance();
    final day = filter.day;
    final leagueId = filter.leagueId;
    await (day == null
        ? prefs.remove(_dayKey)
        : prefs.setString(_dayKey, day.toIso8601String()));
    await (leagueId == null
        ? prefs.remove(_leagueKey)
        : prefs.setInt(_leagueKey, leagueId));
  }
}
