import 'package:tipsterino/src/features/challenges/domain/challenge.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// What the user says about the second pile of a question.
enum MoreLessChoice {
  more,
  less;

  static MoreLessChoice? tryParse(Object? value) =>
      values.where((choice) => choice.name == value).firstOrNull;
}

/// What is counted in a half.
enum MoreLessTopic {
  goalsFor('goals_for'),
  goalsAgainst('goals_against'),
  won('won'),
  drawn('drawn'),
  lost('lost'),
  points('points'),
  homeGoals('home_goals'),
  awayGoals('away_goals'),
  homeWon('home_won'),
  awayWon('away_won'),
  last5Goals('last5_goals'),
  scorerGoals('scorer_goals');

  const MoreLessTopic(this.code);

  /// On the server.
  final String code;

  /// Whether it is about players and not about clubs.
  bool get isAboutPlayers => this == scorerGoals;
}

/// Everything that ended without a result is [over].
enum MoreLessStatus { lobby, playing, finished, over }

enum MoreLessPlayerStatus { invited, joined, playing, done, declined, missed }

class MoreLessPlayer {
  const MoreLessPlayer({
    required this.seat,
    required this.isMe,
    required this.isMachine,
    required this.profile,
    required this.status,
    required this.isHere,
    required this.place,
    required this.hasAnswered,
  });

  factory MoreLessPlayer.fromMap(Map<String, dynamic> map) => MoreLessPlayer(
    seat: map['seat'] as int,
    isMe: map['is_me'] as bool,
    isMachine: map['is_machine'] as bool,
    profile: map['nickname'] == null ? null : FriendProfile.fromMap(map),
    status: MoreLessPlayerStatus.values.byName(map['status'] as String),
    isHere: map['is_here'] as bool,
    place: map['place'] as int?,
    hasAnswered: map['has_answered'] as bool,
  );

  final int seat;
  final bool isMe;
  final bool isMachine;

  /// Null for the machine, and for somebody the user must not see.
  final FriendProfile? profile;
  final MoreLessPlayerStatus status;

  /// Whether the game waited for them before it started.
  final bool isHere;

  /// Null until everybody has played.
  final int? place;

  /// The question that is open, together with the user.
  final bool hasAnswered;

  /// Whether they still can or did take part.
  bool get isIn =>
      status != MoreLessPlayerStatus.declined &&
      status != MoreLessPlayerStatus.missed;
}

/// A club or a player with their pile.
class MoreLessItem {
  const MoreLessItem({
    required this.id,
    required this.name,
    required this.club,
    required this.value,
  });

  final int id;
  final String name;

  /// Whose colours it has. The [name] itself for a club.
  final String club;

  /// Null until the user has answered.
  final int? value;
}

/// A half: five questions, each about an item and the one before it.
class MoreLessRound {
  const MoreLessRound({
    required this.number,
    required this.topic,
    required this.league,
    required this.items,
  });

  factory MoreLessRound.fromMap(Map<String, dynamic> map) => MoreLessRound(
    number: map['round'] as int,
    topic: MoreLessTopic.values.firstWhere(
      (topic) => topic.code == map['topic'],
    ),
    league: map['league'] as String,
    items: [
      for (final item
          in (map['items'] as List<dynamic>).cast<Map<String, dynamic>>())
        MoreLessItem(
          id: item['id'] as int,
          name: item['name'] as String,
          club: item['club'] as String? ?? '',
          value: item['value'] as int?,
        ),
    ],
  );

  /// From 1. The third one is for a draw.
  final int number;
  final MoreLessTopic topic;
  final String league;

  /// Those the user may see, at most six.
  final List<MoreLessItem> items;
}

/// A question of a round.
typedef MoreLessQuestion = ({
  MoreLessRound round,
  MoreLessItem first,
  MoreLessItem second,
});

class MoreLessAnswer {
  const MoreLessAnswer({
    required this.turn,
    required this.seat,
    required this.choice,
    required this.isCaptain,
    required this.goals,
  });

  final int turn;
  final int seat;

  /// Null when the time ran out.
  final MoreLessChoice? choice;
  final bool isCaptain;

  /// 0 for a wrong one, 2 for a right one with the armband.
  final int goals;

  bool get isRight => goals > 0;
}

/// The question the user is at.
class MoreLessTurn {
  const MoreLessTurn({
    required this.turn,
    required this.isPaused,
    required this.myChoice,
    required this.isCaptain,
    required this.timeLeft,
  });

  final int turn;

  /// Whether the user has to ask for it.
  final bool isPaused;

  /// Null until the server has it.
  final MoreLessChoice? myChoice;
  final bool isCaptain;

  /// Null when there is no hurry. A live game counts the pause before it too.
  final Duration? timeLeft;
}

/// Two halves of five questions. See docs/core_logic/more_less.md.
class MoreLessGame {
  const MoreLessGame({
    required this.id,
    required this.isMachine,
    required this.status,
    required this.isCreator,
    required this.isPrevious,
    required this.createdAt,
    required this.expiresAt,
    required this.closedAt,
    required this.isLive,
    required this.result,
    required this.xp,
    required this.nextWinXp,
    required this.players,
    required this.rounds,
    required this.answers,
    required this.current,
  });

  /// Parses the answer of the `get_more_less_game` database function.
  factory MoreLessGame.fromMap(Map<String, dynamic> map) {
    final current = map['current'] as Map<String, dynamic>?;
    final msLeft = current?['ms_left'] as int?;
    return MoreLessGame(
      id: map['id'] as String,
      isMachine: map['mode'] == 'machine',
      status: switch (map['status']) {
        'lobby' => MoreLessStatus.lobby,
        'playing' => MoreLessStatus.playing,
        'finished' => MoreLessStatus.finished,
        _ => MoreLessStatus.over,
      },
      isCreator: map['is_creator'] as bool,
      isPrevious: map['is_previous'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      expiresAt: DateTime.parse(map['expires_at'] as String),
      closedAt: DateTime.tryParse(map['closed_at'] as String? ?? ''),
      isLive: map['is_live'] as bool,
      result: ChallengeResult.values
          .where((result) => result.name == map['result'])
          .firstOrNull,
      xp: map['xp'] as int,
      nextWinXp: map['next_win_xp'] as int,
      players: [
        for (final player
            in (map['players'] as List<dynamic>).cast<Map<String, dynamic>>())
          MoreLessPlayer.fromMap(player),
      ],
      rounds: [
        for (final round
            in (map['rounds'] as List<dynamic>).cast<Map<String, dynamic>>())
          MoreLessRound.fromMap(round),
      ],
      answers: [
        for (final answer
            in (map['answers'] as List<dynamic>).cast<Map<String, dynamic>>())
          MoreLessAnswer(
            turn: answer['turn'] as int,
            seat: answer['seat'] as int,
            choice: MoreLessChoice.tryParse(answer['answer']),
            isCaptain: answer['is_captain'] as bool,
            goals: answer['goals'] as int,
          ),
      ],
      current: current == null
          ? null
          : MoreLessTurn(
              turn: current['turn'] as int,
              isPaused: current['is_paused'] as bool,
              myChoice: MoreLessChoice.tryParse(current['my_answer']),
              isCaptain: current['is_captain'] as bool,
              timeLeft: msLeft == null ? null : Duration(milliseconds: msLeft),
            ),
    );
  }

  final String id;
  final bool isMachine;
  final MoreLessStatus status;
  final bool isCreator;

  /// Whether it is about the season before, as at the start of a season.
  final bool isPrevious;
  final DateTime createdAt;

  /// Until when those who were not here can play.
  final DateTime expiresAt;
  final DateTime? closedAt;

  /// Whether the user plays at the same time as somebody else.
  final bool isLive;

  /// Of the user, among everybody. Null until everybody has played.
  final ChallengeResult? result;

  /// What the user got for it.
  final int xp;

  /// What another win is worth today.
  final int nextWinXp;

  /// The user first.
  final List<MoreLessPlayer> players;
  final List<MoreLessRound> rounds;

  /// Of everybody, up to the last question the user has answered.
  final List<MoreLessAnswer> answers;

  /// Null before and after the user's own game.
  final MoreLessTurn? current;

  static const turnsPerHalf = 5;

  /// Of both halves. What comes after them is for a draw.
  static const turns = 2 * turnsPerHalf;

  /// How long a question is open in a game with a clock.
  static const questionTime = Duration(seconds: 10);

  MoreLessPlayer get me => players.first;

  /// Everybody else who still can or did take part.
  List<MoreLessPlayer> get others => [
    for (final player in players.skip(1))
      if (player.isIn) player,
  ];

  bool get isOpen =>
      status == MoreLessStatus.lobby || status == MoreLessStatus.playing;

  /// How many questions the user has behind them.
  int get answered => answers.isEmpty
      ? 0
      : answers
            .map((answer) => answer.turn)
            .reduce((first, second) => first > second ? first : second);

  static int roundOf(int turn) => (turn - 1) ~/ turnsPerHalf + 1;

  MoreLessRound? round(int number) =>
      rounds.where((round) => round.number == number).firstOrNull;

  /// Null while the user cannot see it.
  MoreLessQuestion? question(int turn) {
    final round = this.round(roundOf(turn));
    final index = (turn - 1) % turnsPerHalf;
    if (round == null || round.items.length < index + 2) return null;
    return (
      round: round,
      first: round.items[index],
      second: round.items[index + 1],
    );
  }

  MoreLessAnswer? answerOf(int seat, int turn) => answers
      .where((answer) => answer.seat == seat && answer.turn == turn)
      .firstOrNull;

  /// The goals of a player in the first [turns] questions, null if they have not
  /// answered any of them.
  int? goalsOf(int seat, int turns) {
    final own = answers.where(
      (answer) => answer.seat == seat && answer.turn <= turns,
    );
    return own.isEmpty ? null : own.fold(0, (sum, own) => sum! + own.goals);
  }

  /// Whether the armband of the half of [turn] is gone.
  bool isCaptainUsed(int turn) => answers.any(
    (answer) =>
        answer.seat == me.seat &&
        answer.isCaptain &&
        roundOf(answer.turn) == roundOf(turn),
  );

  /// Whether others wait for the user to accept or to play.
  bool isWaitingAt(DateTime now) {
    if (isMachine || !isOpen || !now.isBefore(expiresAt)) return false;
    return me.status == MoreLessPlayerStatus.invited ||
        me.status == MoreLessPlayerStatus.playing;
  }
}

/// Somebody to play against.
typedef MoreLessFriend = ({FriendProfile profile, bool isHere});

typedef MoreLessLeague = ({int id, String name});

class MoreLessOptions {
  const MoreLessOptions({
    required this.machineLeft,
    required this.friends,
    required this.leagues,
  });

  factory MoreLessOptions.fromMap(Map<String, dynamic> map) => MoreLessOptions(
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

  /// How many others can be in a game.
  static const maxFriends = 7;

  /// Games against the machine that can still be started today.
  final int machineLeft;

  /// Who is here first.
  final List<MoreLessFriend> friends;

  /// Those with enough numbers to ask about.
  final List<MoreLessLeague> leagues;
}

/// What the server answered to starting, accepting or playing a game.
sealed class MoreLessReply {
  const MoreLessReply();

  factory MoreLessReply.fromMap(Map<String, dynamic> map) =>
      map['status'] == 'rejected'
      ? MoreLessRefused(
          map['reason'] as String,
          limit: map['limit'] as int?,
          friendId: map['friend_id'] as String?,
        )
      : MoreLessAccepted(switch (map['game']) {
          final Map<String, dynamic> game => MoreLessGame.fromMap(game),
          _ => null,
        });
}

class MoreLessAccepted extends MoreLessReply {
  const MoreLessAccepted(this.game);

  /// Null for one that the user cannot see any more.
  final MoreLessGame? game;
}

class MoreLessRefused extends MoreLessReply {
  const MoreLessRefused(this.reason, {this.limit, this.friendId});

  /// Code of the server, see docs/core_logic/more_less.md.
  final String reason;
  final int? limit;
  final String? friendId;
}
