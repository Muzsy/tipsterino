import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// What counts in a round.
enum CardTopic { goals, form, place }

/// Everything that ended without a result is [over].
enum CardBattleStatus { invited, playing, finished, over }

/// A club with its numbers.
class ClubCard {
  const ClubCard({
    required this.number,
    required this.club,
    required this.goals,
    required this.form,
    required this.place,
    this.results,
    this.round,
  });

  factory ClubCard.fromMap(Map<String, dynamic> map) => ClubCard(
    number: map['number'] as int,
    club: map['club'] as String,
    goals: map['goals'] as int,
    form: map['form'] as int,
    place: map['place'] as int,
    results: map['results'] as String?,
    round: map['round'] as int?,
  );

  /// From 1, in the hand of its owner.
  final int number;
  final String club;
  final int goals;

  /// Points from the last five matches, or the wins of the season before.
  final int form;
  final int place;

  /// The last five matches, such as "WWDLW". Null for the season before.
  final String? results;

  /// In which it was laid, null while it is in the hand.
  final int? round;

  int valueOf(CardTopic topic) => switch (topic) {
    CardTopic.goals => goals,
    CardTopic.form => form,
    CardTopic.place => place,
  };
}

enum CardRoundWinner { me, other }

class CardRound {
  const CardRound({
    required this.number,
    required this.topic,
    required this.isMine,
    required this.value,
    required this.isOver,
    this.winner,
    this.otherCard,
  });

  factory CardRound.fromMap(Map<String, dynamic> map) => CardRound(
    number: map['round'] as int,
    topic: CardTopic.values.byName(map['topic'] as String),
    isMine: map['is_mine'] as bool,
    value: map['value'] as int,
    isOver: map['is_over'] as bool,
    winner: CardRoundWinner.values
        .where((winner) => winner.name == map['winner'])
        .firstOrNull,
    otherCard: switch (map['other_card']) {
      final Map<String, dynamic> card => ClubCard.fromMap(card),
      _ => null,
    },
  );

  /// From 1.
  final int number;
  final CardTopic topic;

  /// Whether the user said the topic.
  final bool isMine;

  /// In points.
  final int value;

  /// Whether both have laid a card.
  final bool isOver;

  /// Null for a draw, and before the end.
  final CardRoundWinner? winner;

  /// Null before the end.
  final ClubCard? otherCard;
}

/// Whose step it is.
class CardTurn {
  const CardTurn({
    required this.round,
    required this.value,
    required this.isMine,
    required this.timeLeft,
  });

  final int round;
  final int value;
  final bool isMine;

  /// Null when there is no hurry. It counts the pause before the step too.
  final Duration? timeLeft;
}

/// Five cards against five. See docs/core_logic/card_battle.md.
class CardBattle {
  const CardBattle({
    required this.id,
    required this.status,
    required this.isCreator,
    required this.hasJoined,
    required this.isLive,
    required this.isPrevious,
    required this.league,
    required this.createdAt,
    required this.expiresAt,
    required this.closedAt,
    required this.opponent,
    required this.result,
    required this.isTimedOut,
    required this.xp,
    required this.nextWinXp,
    required this.finalTopic,
    required this.cards,
    required this.rounds,
    required this.turn,
  });

  /// Parses the answer of the `get_card_battle` database function.
  factory CardBattle.fromMap(Map<String, dynamic> map) {
    final turn = map['turn'] as Map<String, dynamic>?;
    final msLeft = turn?['ms_left'] as int?;
    List<Map<String, dynamic>> list(String key) =>
        (map[key] as List<dynamic>).cast<Map<String, dynamic>>();
    return CardBattle(
      id: map['id'] as String,
      status: switch (map['status']) {
        'invited' => CardBattleStatus.invited,
        'playing' => CardBattleStatus.playing,
        'finished' => CardBattleStatus.finished,
        _ => CardBattleStatus.over,
      },
      isCreator: map['is_creator'] as bool,
      hasJoined: map['has_joined'] as bool,
      isLive: map['is_live'] as bool,
      isPrevious: map['is_previous'] as bool,
      league: map['league'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      expiresAt: DateTime.tryParse(map['expires_at'] as String? ?? ''),
      closedAt: DateTime.tryParse(map['closed_at'] as String? ?? ''),
      opponent: switch (map['opponent']) {
        final Map<String, dynamic> opponent => FriendProfile.fromMap(opponent),
        _ => null,
      },
      result: ChallengeResult.values
          .where((result) => result.name == map['result'])
          .firstOrNull,
      isTimedOut: map['is_timed_out'] as bool,
      xp: map['xp'] as int,
      nextWinXp: map['next_win_xp'] as int,
      finalTopic: CardTopic.values.byName(map['final_topic'] as String),
      cards: [for (final card in list('cards')) ClubCard.fromMap(card)],
      rounds: [for (final round in list('rounds')) CardRound.fromMap(round)],
      turn: turn == null
          ? null
          : CardTurn(
              round: turn['round'] as int,
              value: turn['value'] as int,
              isMine: turn['is_mine'] as bool,
              timeLeft: msLeft == null ? null : Duration(milliseconds: msLeft),
            ),
    );
  }

  final String id;
  final CardBattleStatus status;
  final bool isCreator;

  /// Whether the one who was invited has accepted it.
  final bool hasJoined;

  /// Whether both are here, and a step takes seconds.
  final bool isLive;

  /// Whether the numbers are of the season before, as at the start of a season.
  final bool isPrevious;
  final String league;
  final DateTime createdAt;

  /// Until when the next step can be made. Null when it is over.
  final DateTime? expiresAt;
  final DateTime? closedAt;

  /// Null for the machine.
  final FriendProfile? opponent;

  /// Of the user, null before the end.
  final ChallengeResult? result;

  /// Whether it ended because somebody did not step in time.
  final bool isTimedOut;

  /// What the user got for it.
  final int xp;

  /// What another win is worth today.
  final int nextWinXp;

  /// Of the last round. Both know it from the start.
  final CardTopic finalTopic;

  /// The user's own ones, the best club first. Empty before accepting.
  final List<ClubCard> cards;

  /// Those that somebody has begun.
  final List<CardRound> rounds;
  final CardTurn? turn;

  static const lastRound = 5;
  static const pointsToWin = 3;

  /// How long a step takes in a live game.
  static const turnTime = Duration(seconds: 15);

  bool get isMachine => opponent == null;

  bool get isOpen =>
      status == CardBattleStatus.invited || status == CardBattleStatus.playing;

  /// How many cards were laid; more in a later state.
  int get steps => rounds.fold(0, (sum, round) => sum + (round.isOver ? 2 : 1));

  int get roundsOver => rounds.where((round) => round.isOver).length;

  CardRound? round(int number) =>
      rounds.where((round) => round.number == number).firstOrNull;

  ClubCard? cardOf(int round) =>
      cards.where((card) => card.round == round).firstOrNull;

  /// After the first [rounds].
  int pointsOf(CardRoundWinner side, int rounds) {
    final points = this.rounds
        .where((round) => round.number <= rounds && round.winner == side)
        .fold(0, (sum, round) => sum + round.value);
    return points > pointsToWin ? pointsToWin : points;
  }

  /// Whether the user has said this topic already.
  bool isUsed(CardTopic topic) =>
      rounds.any((round) => round.isMine && round.topic == topic);

  /// Whether the user has to accept it.
  bool get isInvitation => isOpen && !isCreator && !hasJoined;

  /// Whether the other one waits for the user to accept or to step.
  bool isWaitingAt(DateTime now) {
    final expiresAt = this.expiresAt;
    if (isMachine || !isOpen || expiresAt == null || !now.isBefore(expiresAt)) {
      return false;
    }
    return isInvitation || (turn?.isMine ?? false);
  }
}

/// Somebody to play against.
typedef CardBattleFriend = ({FriendProfile profile, bool isHere});

typedef CardBattleLeague = ({int id, String name});

class CardBattleOptions {
  const CardBattleOptions({
    required this.machineLeft,
    required this.friends,
    required this.leagues,
  });

  factory CardBattleOptions.fromMap(Map<String, dynamic> map) =>
      CardBattleOptions(
        machineLeft: map['machine_left'] as int,
        friends: [
          for (final friend
              in (map['friends'] as List<dynamic>).cast<Map<String, dynamic>>())
            (
              profile: FriendProfile.fromMap(friend),
              isHere: friend['is_here'] as bool,
            ),
        ],
        leagues: [
          for (final league
              in (map['leagues'] as List<dynamic>).cast<Map<String, dynamic>>())
            (id: league['id'] as int, name: league['name'] as String),
        ],
      );

  /// Games against the machine that can still be started today.
  final int machineLeft;

  /// Who is here first.
  final List<CardBattleFriend> friends;

  /// Those with enough clubs.
  final List<CardBattleLeague> leagues;
}

/// What the server answered to starting, accepting or playing a game.
sealed class CardBattleReply {
  const CardBattleReply();

  factory CardBattleReply.fromMap(Map<String, dynamic> map) =>
      map['status'] == 'rejected'
      ? CardBattleRefused(map['reason'] as String, limit: map['limit'] as int?)
      : CardBattleAccepted(switch (map['battle']) {
          final Map<String, dynamic> battle => CardBattle.fromMap(battle),
          _ => null,
        });
}

class CardBattleAccepted extends CardBattleReply {
  const CardBattleAccepted(this.battle);

  /// Null for one that the user cannot see any more.
  final CardBattle? battle;
}

class CardBattleRefused extends CardBattleReply {
  const CardBattleRefused(this.reason, {this.limit});

  /// Code of the server, see docs/core_logic/card_battle.md.
  final String reason;
  final int? limit;
}
