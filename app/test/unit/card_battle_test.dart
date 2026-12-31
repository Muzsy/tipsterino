import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/features/card_battle/domain/card_battle.dart';
import 'package:tipsterino/src/features/card_battle/presentation/card_battle_labels.dart';

import '../support/fake_card_battle_repository.dart';

void main() {
  test('points count up to a round, three at most', () {
    final battle = testCardBattle(
      'b',
      rounds: [
        testCardRound(1, winner: 'me'),
        testCardRound(2, isMine: false, winner: 'draw'),
        testCardRound(3, topic: 'form', winner: 'other', value: 2),
        testCardRound(4, isMine: false),
      ],
    );
    expect(battle.steps, 7);
    expect(battle.roundsOver, 3);
    expect(battle.pointsOf(CardRoundWinner.me, 3), 1);
    expect(battle.pointsOf(CardRoundWinner.other, 2), 0);
    expect(battle.pointsOf(CardRoundWinner.other, 3), 2);
    expect(battle.isUsed(CardTopic.form), isTrue);
    expect(battle.isUsed(CardTopic.place), isFalse);
    final rich = testCardBattle(
      'b',
      rounds: [
        testCardRound(1, winner: 'me', value: 2),
        testCardRound(2, winner: 'me', value: 2),
      ],
    );
    expect(rich.pointsOf(CardRoundWinner.me, 5), 3);
  });

  test('a friend waits only for the step of the user', () {
    final now = DateTime.utc(2030, 1, 9, 12);
    CardBattle at(bool isMine) => testCardBattle(
      'b',
      mode: 'friend',
      turn: testCardTurn(1, isMine: isMine),
    );
    expect(at(true).isWaitingAt(now), isTrue);
    expect(at(false).isWaitingAt(now), isFalse);
    expect(at(true).isWaitingAt(DateTime.utc(2030, 1, 11)), isFalse);
    expect(
      testCardBattle('b', turn: testCardTurn(1)).isWaitingAt(now),
      isFalse,
    );
  });

  test('a rule names the season and what is counted, in both languages', () {
    for (final loc in [AppLocalizationsHu(), AppLocalizationsEn()]) {
      expect({
        for (final isPrevious in [true, false])
          for (final topic in CardTopic.values)
            loc.cardRule(topic, testCardBattle('b', isPrevious: isPrevious)),
      }, hasLength(6));
    }
  });

  test('only the very long names are shortened', () {
    final names = [
      for (final card in testCardBattle('b').cards) cardName(card),
    ];
    expect(names, contains('Manchester City'));
    expect(names, contains('Gladbach'));
  });
}
