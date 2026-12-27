import 'push_browser.dart';

PushBrowser createPushBrowser() => _NoPushBrowser();

class _NoPushBrowser implements PushBrowser {
  @override
  bool get isSupported => false;

  @override
  bool get isBlocked => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<BrowserSubscription?> currentSubscription() async => null;

  @override
  Future<BrowserSubscription> subscribe(String publicKey) =>
      throw UnsupportedError('No notifications outside a browser');

  @override
  Future<void> unsubscribe() async {}

  @override
  Stream<String> get openedPaths => const Stream.empty();
}
