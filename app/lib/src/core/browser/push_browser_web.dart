import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'push_browser.dart';

PushBrowser createPushBrowser() => _WebPushBrowser();

extension type _WorkerMessage(JSObject _) implements JSObject {
  external String? get openPath;
}

class _WebPushBrowser implements PushBrowser {
  static const _worker = 'push-worker.js';

  // An iPhone has these only on a page opened from the home screen.
  @override
  bool get isSupported =>
      globalContext.has('PushManager') &&
      globalContext.has('Notification') &&
      (web.window.navigator as JSObject).has('serviceWorker');

  @override
  bool get isBlocked => web.Notification.permission == 'denied';

  @override
  Future<bool> requestPermission() async =>
      (await web.Notification.requestPermission().toDart).toDart == 'granted';

  Future<web.PushSubscription?> _current() async {
    final registration = await web.window.navigator.serviceWorker
        .getRegistration()
        .toDart;
    return registration?.pushManager.getSubscription().toDart;
  }

  @override
  Future<BrowserSubscription?> currentSubscription() async {
    final subscription = await _current();
    return subscription == null ? null : _read(subscription);
  }

  @override
  Future<BrowserSubscription> subscribe(String publicKey) async {
    final container = web.window.navigator.serviceWorker;
    await container.register(_worker.toJS).toDart;
    // Subscribing needs a worker that has started.
    final registration = await container.ready.toDart;
    final subscription = await registration.pushManager
        .subscribe(
          web.PushSubscriptionOptionsInit(
            userVisibleOnly: true,
            applicationServerKey: publicKey.toJS,
          ),
        )
        .toDart;
    return _read(subscription);
  }

  @override
  Future<void> unsubscribe() async {
    await (await _current())?.unsubscribe().toDart;
  }

  @override
  Stream<String> get openedPaths => !isSupported
      ? const Stream.empty()
      : const web.EventStreamProvider<web.MessageEvent>('message')
            .forTarget(web.window.navigator.serviceWorker)
            .map((event) => _WorkerMessage(event.data! as JSObject).openPath)
            .where((path) => path != null)
            .cast<String>();

  BrowserSubscription _read(web.PushSubscription subscription) =>
      BrowserSubscription(
        endpoint: subscription.endpoint,
        p256dh: _base64Url(subscription.getKey('p256dh')),
        auth: _base64Url(subscription.getKey('auth')),
        publicKey: _base64Url(subscription.options.applicationServerKey),
      );

  static String _base64Url(JSArrayBuffer? bytes) => bytes == null
      ? ''
      : base64Url.encode(bytes.toDart.asUint8List()).replaceAll('=', '');
}
