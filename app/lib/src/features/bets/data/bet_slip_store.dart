import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/bet_slip.dart';

/// Keeps the unsubmitted slip on the device.
class BetSlipStore {
  const BetSlipStore();

  static const _key = 'bet_slip';

  Future<BetSlip> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null) return const BetSlip();
    return BetSlip.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> save(BetSlip slip) async {
    final prefs = await SharedPreferences.getInstance();
    if (slip.picks.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, jsonEncode(slip.toJson()));
    }
  }
}
