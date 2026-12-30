import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/features/surprises/surprises.dart';

void main() {
  for (final loc in [AppLocalizationsHu(), AppLocalizationsEn()]) {
    group(loc.localeName, () {
      final calendar = loc.bannerCalendar;

      test('every line has three short pieces', () {
        for (final text in [
          loc.surprise_names,
          loc.surprise_players,
          loc.surprise_sentences,
          loc.surprise_days,
        ]) {
          for (final line in text.split('\n')) {
            final pieces = line.split('=').last.split('|');
            expect(pieces, hasLength(3), reason: line);
            for (final piece in pieces) {
              expect(piece.trim(), piece);
              expect(piece.length, inInclusiveRange(1, 11), reason: line);
            }
          }
        }
        expect(loc.robotPoked, hasLength(Pokeable.pokes - 1));
      });

      test('the names come two or three times in every month', () {
        for (var month = 0; month < 120; month++) {
          final all = [
            for (
              var day = DateTime.utc(2027, 1 + month);
              day.month == month % 12 + 1;
              day = day.add(const Duration(days: 1))
            )
              calendar.on(day)?.pieces.join('|'),
          ];
          final names = all.where((words) => words == loc.surprise_names);
          expect(names.length, inInclusiveRange(2, 3), reason: '$month');
          // Something to notice, but not every day.
          expect(all.nonNulls.length, inInclusiveRange(12, 18));
        }
      });

      test('every joke comes before one is repeated', () {
        final lines = '${loc.surprise_players}\n${loc.surprise_sentences}'
            .split('\n');
        final seen = <String>[];
        for (
          var day = DateTime.utc(2027);
          day.year < 2030;
          day = day.add(const Duration(days: 1))
        ) {
          final words = calendar.on(day)?.pieces.join('|');
          if (lines.contains(words)) seen.add(words!);
        }
        // From the start of a round.
        final first = (2027 * 12 * BannerCalendar.jokesPerMonth) % lines.length;
        final round = seen.skip(lines.length - first).take(lines.length);
        expect(round.toSet(), lines.toSet());
      });

      test('only the date counts, and a fixed day is every year the same', () {
        expect(
          calendar.on(DateTime(2027, 11, 25, 23, 59))!.pieces,
          calendar.on(DateTime.utc(2031, 11, 25))!.pieces,
        );
        expect(calendar.on(DateTime(2027, 11, 25))!.pieces, contains('1953'));
      });
    });
  }

  test('the calendar stays the same on every device', () {
    final calendar = AppLocalizationsHu().bannerCalendar;
    final names = [
      for (var day = 1; day <= 31; day++)
        if (calendar.on(DateTime(2027, 1, day))?.pieces.first == 'Fanni') day,
    ];
    expect(names, _january);
  });
}

const _january = [3, 8];
