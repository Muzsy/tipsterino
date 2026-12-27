import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/browser/website.dart';

/// The release this app was built from. Only scripts/build_web.sh sets it;
/// without it nothing is checked.
final ownReleaseProvider = Provider<String>(
  (_) => const String.fromEnvironment('RELEASE_ID'),
);

final servedReleaseProvider = Provider<Future<String?> Function()>(
  (_) => fetchServedRelease,
);

final reloadPageProvider = Provider<void Function()>((_) => reloadPage);

/// Whether the server gives out another release than the one in this open page.
/// Checked regularly, and when the user comes back to the page.
class AppUpdateNotifier extends Notifier<bool> {
  static const checkInterval = Duration(minutes: 10);

  String? _served;
  String? _dismissed;

  @override
  bool build() {
    if (ref.watch(ownReleaseProvider).isEmpty) return false;
    final lifecycle = AppLifecycleListener(onShow: _check);
    final timer = Timer.periodic(checkInterval, (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.hidden) {
        _check();
      }
    });
    ref.onDispose(() {
      lifecycle.dispose();
      timer.cancel();
    });
    return false;
  }

  Future<void> _check() async {
    try {
      final served = await ref.read(servedReleaseProvider)();
      if (served == null) return;
      _served = served;
      state = served != ref.read(ownReleaseProvider) && served != _dismissed;
    } catch (error) {
      // Usually no connection. The next check tries again.
      debugPrint('Checking for a new release failed: $error');
    }
  }

  /// Says no more about this release, only about a later one.
  void dismiss() {
    _dismissed = _served;
    state = false;
  }
}

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, bool>(
  AppUpdateNotifier.new,
);
