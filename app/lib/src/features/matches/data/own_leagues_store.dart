import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the leagues the user marked with a star on the device.
class OwnLeaguesStore {
  const OwnLeaguesStore();

  static const _key = 'own_leagues';

  /// Null until the user changes any of them.
  Future<Set<int>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key)?.map(int.tryParse).nonNulls.toSet();
  }

  Future<void> save(Set<int> leagueIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [for (final id in leagueIds) '$id']);
  }
}
