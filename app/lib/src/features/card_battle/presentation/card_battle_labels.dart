import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/tasks/presentation/widgets/task_card.dart';
import 'package:tipsterino/src/shared/text/hungarian_article.dart';

import '../domain/card_battle.dart';

/// Names that are too long for a card, by the way the match source writes them.
const _shortNames = {
  'Borussia Monchengladbach': 'Gladbach',
  'Borussia Mönchengladbach': 'Gladbach',
};

/// What a card calls its club: the whole name, or what everybody calls it.
String cardName(ClubCard card) => _shortNames[card.club] ?? card.club;

extension CardBattleLabels on AppLocalizations {
  String cardOpponent(CardBattle battle) =>
      battle.opponent?.nickname ?? penalty_machine;

  String _named(ClubCard card, {bool isFirst = false}) => localeName == 'hu'
      ? withHungarianArticle(cardName(card), isFirst: isFirst)
      : cardName(card);

  String cardTopic(CardTopic topic, CardBattle battle) =>
      card_battle_topic(_code(topic, battle));

  /// On a card, where there is little room.
  String cardTopicShort(CardTopic topic, {required bool isPrevious}) =>
      card_battle_topic_short(
        topic == CardTopic.form && isPrevious ? 'won' : topic.name,
      );

  /// Without the last five matches the wins count.
  static String _code(CardTopic topic, CardBattle battle) =>
      topic == CardTopic.form && battle.isPrevious ? 'won' : topic.name;

  String cardValue(ClubCard card, CardTopic topic) => topic == CardTopic.place
      ? card_battle_place(card.place)
      : '${card.valueOf(topic)}';

  String cardRule(CardTopic topic, CardBattle battle) => battle.isPrevious
      ? card_battle_rule_previous(_code(topic, battle))
      : card_battle_rule(topic.name);

  String cardLeague(CardBattle battle) =>
      card_battle_league(battle.league, '${battle.isPrevious}');

  String cardWhatFor(ClubCard card) => card_battle_what_for(_named(card));

  /// For a screen reader.
  String cardLabel(ClubCard card, {required bool isPrevious}) =>
      card_battle_card(
        cardName(card),
        card.goals,
        isPrevious ? 'won' : 'form',
        card.form,
        card.place,
      );

  /// Why a round ended as it did, the stronger card first.
  String cardOutcome(CardBattle battle, CardRound round) {
    final mine = battle.cardOf(round.number);
    final other = round.otherCard;
    if (mine == null || other == null) return '';
    final topic = round.topic;
    final values = card_battle_score(mine.valueOf(topic), other.valueOf(topic));
    if (round.winner == null) {
      return card_battle_draw(values, round.value + 1);
    }
    final isMine = round.winner == CardRoundWinner.me;
    final (winner, loser) = isMine ? (mine, other) : (other, mine);
    if (mine.valueOf(topic) == other.valueOf(topic)) {
      return card_battle_draw_last(values, _named(winner));
    }
    if (topic == CardTopic.place) {
      return card_battle_places(
        '${battle.isPrevious}',
        _named(winner, isFirst: true),
        winner.place,
        _named(loser),
        loser.place,
      );
    }
    return card_battle_better(
      _code(topic, battle),
      card_battle_score(winner.valueOf(topic), loser.valueOf(topic)),
      _named(winner),
    );
  }

  /// Large, over the cards.
  String cardVerdict(CardBattle battle, CardRound round) =>
      switch (round.winner) {
        CardRoundWinner.me => card_battle_yours,
        CardRoundWinner.other when battle.isMachine => card_battle_robots,
        CardRoundWinner.other => card_battle_theirs(cardOpponent(battle)),
        null => card_battle_even,
      };

  /// What the machine says to the end of a round.
  String cardRobotLine(CardRound round) {
    final lines = switch (round.winner) {
      CardRoundWinner.other => [
        card_battle_robot_won_1,
        card_battle_robot_won_2,
        card_battle_robot_won_3,
      ],
      CardRoundWinner.me => [
        card_battle_robot_lost_1,
        card_battle_robot_lost_2,
        card_battle_robot_lost_3,
      ],
      null => [card_battle_robot_even],
    };
    return lines[round.number % lines.length];
  }

  String cardResult(CardBattle battle) =>
      switch ((battle.result, battle.isMachine)) {
        (ChallengeResult.won, true) => machine_status_won,
        (_, true) => machine_status_lost,
        (ChallengeResult.won, _) => challenges_result_won(cardOpponent(battle)),
        _ => challenges_result_lost(cardOpponent(battle)),
      };

  /// How it stands, in the lists of the games.
  String cardStatus(CardBattle battle, DateTime now) {
    if (battle.status == CardBattleStatus.finished) return cardResult(battle);
    final expiresAt = battle.expiresAt;
    if (battle.isWaitingAt(now) && expiresAt != null) {
      return card_battle_status_waiting(timeLeft(expiresAt.difference(now)));
    }
    return battle.isMachine || (battle.turn?.isMine ?? false)
        ? card_battle_status_open
        : card_battle_status_sent;
  }

  String cardRefusal(
    CardBattleRefused refusal,
    String? name,
  ) => switch (refusal) {
    CardBattleRefused(reason: 'too_many_games', :final limit?) =>
      more_less_error_limit(limit),
    CardBattleRefused(reason: 'no_data') => card_battle_no_data,
    CardBattleRefused(reason: 'already_open') => card_battle_error_open,
    CardBattleRefused(reason: 'declined_today') => more_less_error_declined(
      name ?? more_less_somebody,
    ),
    CardBattleRefused(reason: 'not_friends') => challenges_error_not_friends,
    CardBattleRefused(reason: 'not_found' || 'closed') => more_less_not_found,
    _ => unknown_error_try_again,
  };
}
