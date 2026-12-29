/// The way to the home screen, which depends on the browser and its version.
enum InstallGuide {
  /// Opened inside another app, such as Messenger, which cannot do it.
  inApp,

  /// Safari of iOS 27: sharing is in the page menu, left of the address.
  safariPageMenu,

  /// Safari of iOS 26: sharing is behind the three dots, right of the address.
  safariDots,

  /// The older Safari: the Share button is below the page.
  safariBottom,

  /// Safari of an iPad: the Share button is at the top.
  safariTop,

  /// Chrome of an iPhone: the Share button is in the address bar.
  iosChrome,

  /// Any other browser of an iPhone.
  iosOther,

  android;

  /// Reads the [userAgent] of the browser. From iOS 26 on Safari hides the
  /// version of the system, only its own version is true.
  static InstallGuide of(String userAgent, {required bool isIOS}) {
    if (_otherApps.hasMatch(userAgent)) return inApp;
    if (!isIOS) return android;
    if (userAgent.contains('CriOS/')) return iosChrome;
    if (_otherIosBrowsers.hasMatch(userAgent)) return iosOther;
    // Pages inside other apps leave it out.
    if (!userAgent.contains('Safari/')) return inApp;
    final version = _safariVersion.firstMatch(userAgent)?.group(1);
    if (version == null) return iosOther;
    if (!userAgent.contains('iPhone')) return safariTop;
    return switch (int.parse(version)) {
      >= 27 => safariPageMenu,
      26 => safariDots,
      _ => safariBottom,
    };
  }

  static final _otherApps = RegExp(
    r'FBAN|FBAV|FB_IAB|Messenger|Instagram|WhatsApp|Viber|TikTok|musical_ly|'
    r'Bytedance|Snapchat|Pinterest|LinkedInApp|Twitter|GSA/|; wv\)',
    caseSensitive: false,
  );
  static final _otherIosBrowsers = RegExp(
    r'FxiOS/|EdgiOS/|OPiOS/|OPT/|OPX/|DuckDuckGo/|Ddg/|Brave/|YaBrowser/',
  );
  static final _safariVersion = RegExp(r'Version/(\d+)');
}
