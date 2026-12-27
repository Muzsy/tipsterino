import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/src/core/browser/installed_page.dart';

/// Whether the app runs in the browser of a phone, where it can still be put on
/// the home screen.
final isInMobileBrowserProvider = Provider<bool>(
  (_) =>
      kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android) &&
      !isInstalledPage(),
);

/// Whether to show how to put the app on the home screen, until it is closed.
class InstallHintNotifier extends AsyncNotifier<bool> {
  static const _closedKey = 'install_hint_closed';

  @override
  Future<bool> build() async {
    if (!ref.watch(isInMobileBrowserProvider)) return false;
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_closedKey) ?? false);
  }

  Future<void> close() async {
    state = const AsyncData(false);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_closedKey, true);
    } catch (error) {
      debugPrint('Saving the closed hint failed: $error');
    }
  }
}

final installHintProvider = AsyncNotifierProvider<InstallHintNotifier, bool>(
  InstallHintNotifier.new,
);
