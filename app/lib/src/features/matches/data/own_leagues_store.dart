import 'package:shared_preferences/shared_preferences.dart';

/// The leagues with a star as this device knows them.
class StoredOwnLeagues {
  const StoredOwnLeagues({this.ids, this.owner, this.isUnsaved = false});

  /// Null until chosen.
  final Set<int>? ids;

  /// The user they belong to, null when a guest chose them. Kept after signing
  /// out, so that the next user does not inherit them.
  final String? owner;

  /// Chosen by [owner], but has not reached the account yet.
  final bool isUnsaved;
}

/// Keeps the leagues the user marked with a star on the device.
class OwnLeaguesStore {
  const OwnLeaguesStore();

  static const _idsKey = 'own_leagues';
  static const _ownerKey = 'own_leagues_account';
  static const _unsavedKey = 'own_leagues_unsaved';

  Future<StoredOwnLeagues> load() async {
    final prefs = await SharedPreferences.getInstance();
    return StoredOwnLeagues(
      ids: prefs.getStringList(_idsKey)?.map(int.tryParse).nonNulls.toSet(),
      owner: prefs.getString(_ownerKey),
      isUnsaved: prefs.getBool(_unsavedKey) ?? false,
    );
  }

  Future<void> save(StoredOwnLeagues stored) async {
    final prefs = await SharedPreferences.getInstance();
    final StoredOwnLeagues(:ids, :owner, :isUnsaved) = stored;
    await (ids == null
        ? prefs.remove(_idsKey)
        : prefs.setStringList(_idsKey, [for (final id in ids) '$id']));
    await (owner == null
        ? prefs.remove(_ownerKey)
        : prefs.setString(_ownerKey, owner));
    await prefs.setBool(_unsavedKey, isUnsaved);
  }
}
