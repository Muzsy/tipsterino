import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/core/navigation/auth_redirect.dart';

void main() {
  test('email links open the app on a phone', () {
    expect(
      authRedirectUri('/auth/callback/reset', isWeb: false),
      'io.tipsterino://auth-callback/auth/callback/reset',
    );
  });

  test('email links open the same website in a browser', () {
    expect(
      authRedirectUri(
        '/auth/callback',
        isWeb: true,
        base: Uri.parse('https://tipsterino.hu/auth/register?from=/bets#x'),
      ),
      'https://tipsterino.hu/auth/callback',
    );
  });
}
