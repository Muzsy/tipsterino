import 'package:tipsterino/src/core/browser/install_browser.dart';

InstallBrowser createInstallBrowser() => const _NoInstallBrowser();

class _NoInstallBrowser implements InstallBrowser {
  const _NoInstallBrowser();

  @override
  String get userAgent => '';

  @override
  bool get canPrompt => false;

  @override
  Future<bool> prompt() async => false;
}
