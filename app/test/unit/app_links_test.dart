import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/core/config/app_links.dart';

void main() {
  String termsFor(String locale, {String english = 'en'}) =>
      AppLinks.termsFor(locale, hungarian: 'hu', english: english);

  test('the terms open in the language of the app', () {
    expect(termsFor('hu'), 'hu');
    expect(termsFor('en'), 'en');
  });

  test('without an English address the Hungarian terms open', () {
    expect(termsFor('en', english: ''), 'hu');
  });
}
