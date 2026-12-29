/// What the browser can do to put the website on the home screen.
library;

export 'install_browser_none.dart'
    if (dart.library.js_interop) 'install_browser_web.dart';

abstract class InstallBrowser {
  String get userAgent;

  /// Whether the browser can show its own window for it now.
  bool get canPrompt;

  /// Whether the player accepted. Browsers allow it only right after a tap, so
  /// nothing may be awaited before it.
  Future<bool> prompt();
}
