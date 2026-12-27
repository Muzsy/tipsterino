/// Notifications of the browser while the website is closed (Web Push).
library;

export 'push_browser_none.dart'
    if (dart.library.js_interop) 'push_browser_web.dart';

/// Where the server can reach this browser, and its keys.
class BrowserSubscription {
  const BrowserSubscription({
    required this.endpoint,
    required this.p256dh,
    required this.auth,
    required this.publicKey,
  });

  final String endpoint;
  final String p256dh;
  final String auth;

  /// The key of the server it was made for.
  final String publicKey;
}

abstract class PushBrowser {
  bool get isSupported;

  /// Whether the user forbade notifications of this site.
  bool get isBlocked;

  /// Asks the user, unless they have answered before. Browsers allow it only
  /// right after a tap, so nothing may be awaited before it.
  Future<bool> requestPermission();

  Future<BrowserSubscription?> currentSubscription();

  Future<BrowserSubscription> subscribe(String publicKey);

  Future<void> unsubscribe();

  /// The addresses in the app that tapped notifications lead to, if the website
  /// was open.
  Stream<String> get openedPaths;
}
