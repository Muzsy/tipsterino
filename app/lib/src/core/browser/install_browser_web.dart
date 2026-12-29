import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'package:tipsterino/src/core/browser/install_browser.dart';

/// Set by web/install-prompt.js.
@JS('installPrompt')
external _InstallPrompt? get _installPrompt;

extension type _InstallPrompt(JSObject _) implements JSObject {
  external bool isReady();
  external JSPromise<JSBoolean> show();
}

InstallBrowser createInstallBrowser() => const _WebInstallBrowser();

class _WebInstallBrowser implements InstallBrowser {
  const _WebInstallBrowser();

  @override
  String get userAgent => web.window.navigator.userAgent;

  @override
  bool get canPrompt => _installPrompt?.isReady() ?? false;

  @override
  Future<bool> prompt() async => (await _installPrompt!.show().toDart).toDart;
}
