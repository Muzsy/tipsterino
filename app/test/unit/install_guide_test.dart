import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/settings/domain/install_guide.dart';

void main() {
  const iPhone =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko)';
  const iPad =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko)';
  const android =
      'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 '
      '(KHTML, like Gecko)';

  const cases = {
    '$iPhone Version/27.0 Mobile/15E148 Safari/604.1':
        InstallGuide.safariPageMenu,
    '$iPhone Version/26.5 Mobile/15E148 Safari/604.1': InstallGuide.safariDots,
    '$iPhone Version/18.6 Mobile/15E148 Safari/604.1':
        InstallGuide.safariBottom,
    '$iPad Version/27.0 Safari/605.1.15': InstallGuide.safariTop,
    '$iPhone CriOS/143.0.0.0 Mobile/15E148 Safari/604.1':
        InstallGuide.iosChrome,
    '$iPhone FxiOS/146.0 Mobile/15E148 Safari/605.1.15': InstallGuide.iosOther,
    '$iPhone Mobile/15E148 [FBAN/MessengerForiOS;FBAV/500.0]':
        InstallGuide.inApp,
    '$iPhone Mobile/15E148': InstallGuide.inApp,
  };
  for (final MapEntry(key: userAgent, value: guide) in cases.entries) {
    test('$userAgent is $guide', () {
      expect(InstallGuide.of(userAgent, isIOS: true), guide);
    });
  }

  test('an Android browser has a menu, a page inside an app does not', () {
    expect(
      InstallGuide.of(
        '$android Chrome/143.0.0.0 Mobile Safari/537.36',
        isIOS: false,
      ),
      InstallGuide.android,
    );
    expect(
      InstallGuide.of(
        'Mozilla/5.0 (Linux; Android 16; SM-S921B; wv) AppleWebKit/537.36 '
        'Version/4.0 Chrome/143.0.0.0 Mobile Safari/537.36',
        isIOS: false,
      ),
      InstallGuide.inApp,
    );
  });
}
