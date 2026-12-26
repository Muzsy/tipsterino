import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

void main() {
  final hungarian = AppLocalizationsHu();
  final english = AppLocalizationsEn();
  // CLDR puts a narrow space before AM and PM.
  String plain(String text) => text.replaceAll('\u202f', ' ');

  setUpAll(initializeDateFormatting);

  test('dates follow the language', () {
    final time = DateTime(DateTime.now().year, 12, 6, 20, 5);
    expect(hungarian.dateTime(time), startsWith('dec. 6., '));
    expect(hungarian.dateTime(time), endsWith(' 20:05'));
    expect(plain(english.dateTime(time)), endsWith(', Dec 6 8:05 PM'));
    expect(hungarian.time(time), '20:05');
    expect(plain(english.time(time)), '8:05 PM');
  });

  test('a date of another year shows the year', () {
    final time = DateTime(2020, 12, 6, 20, 5);
    expect(hungarian.dateTime(time), '2020. dec. 6., V 20:05');
    expect(plain(english.dateTime(time)), 'Sun, Dec 6, 2020 8:05 PM');
  });

  test('the time is local', () {
    final time = DateTime.utc(2020, 12, 6, 20, 5);
    expect(hungarian.dateTime(time), hungarian.dateTime(time.toLocal()));
  });
}
