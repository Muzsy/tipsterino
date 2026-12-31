import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/features/more_less/domain/more_less_game.dart';
import 'package:tipsterino/src/features/more_less/presentation/more_less_labels.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/pile.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/fake_more_less_repository.dart';

void main() {
  final hu = AppLocalizationsHu();

  MoreLessGame about(String topic, {bool isPrevious = false}) => testMoreLess(
    'g',
    isPrevious: isPrevious,
    rounds: [testMoreLessRound(topic: topic)],
  );

  test('a question names the season and what is counted', () {
    final game = about('goals_for');
    expect(
      hu.moreLessQuestion(game, game.question(1)!),
      'Ebben a szezonban több gólt lőtt a Fulham, vagy kevesebbet?',
    );
    final previous = about('away_won', isPrevious: true);
    expect(
      hu.moreLessQuestion(previous, previous.question(1)!),
      'Az előző szezonban idegenben többször nyert a Fulham, vagy kevesebbszer?',
    );
    expect(
      AppLocalizationsEn().moreLessQuestion(game, game.question(1)!),
      'This season, did Fulham score more goals or fewer?',
    );
  });

  test('every topic has its own name and question in both languages', () {
    for (final loc in [hu, AppLocalizationsEn()]) {
      expect({
        for (final topic in MoreLessTopic.values)
          loc.more_less_topic(topic.code),
      }, hasLength(MoreLessTopic.values.length));
    }
    // Players have no article.
    final game = about('scorer_goals');
    expect(
      hu.moreLessQuestion(game, game.question(1)!),
      'Ebben a szezonban több gólt lőtt Fulham, vagy kevesebbet?',
    );
  });

  test('the second number is a secret until the answer', () {
    final game = about('won');
    expect(game.question(1)!.second.value, isNull);
    expect(hu.moreLessValues(game.question(1)!), isNull);
    expect(game.question(2), isNull);
  });

  test('goals count up to a question', () {
    final game = testMoreLess(
      'g',
      answers: [
        testMoreLessAnswer(1, 1, goals: 2, isCaptain: true),
        testMoreLessAnswer(1, 2, goals: 0),
        testMoreLessAnswer(2, 1),
      ],
    );
    expect(game.answered, 2);
    expect(game.goalsOf(1, 1), 2);
    expect(game.goalsOf(1, 2), 3);
    expect(game.goalsOf(2, 2), 0);
    expect(game.goalsOf(3, 2), isNull);
    expect(game.isCaptainUsed(5), isTrue);
    expect(game.isCaptainUsed(6), isFalse);
  });

  for (final look in AppLook.values) {
    test('${look.name}: a pile of any height fits', () {
      for (final count in [0, 1, 12, 34, 70, 114]) {
        final layout = PileLayout(look, MoreLessTopic.points, count);
        expect(layout.topOf(count), greaterThanOrEqualTo(0));
        final places = {for (var i = 0; i < count; i++) layout.placeOf(i)};
        expect(places, hasLength(count));
        expect(
          places.every(
            (place) => (Offset.zero & PileLayout.size).contains(place),
          ),
          isTrue,
        );
      }
    });

    test('${look.name}: nobody waits long for a pile', () {
      for (final (count, mark) in [(0, 5), (1, 30), (40, 38), (110, 20)]) {
        final pour = PilePour(look, count, mark);
        expect(pour.duration, lessThan(const Duration(milliseconds: 2400)));
        expect(pour.landedAt(pour.duration.inMilliseconds.toDouble()), count);
      }
    });
  }
}
