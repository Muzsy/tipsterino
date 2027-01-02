import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

class FootballQuizQuestion {
  FootballQuizQuestion.fromJson(Map<String, dynamic> json)
    : prompt = json['prompt'] as String,
      options = List<String>.from(json['options'] as List),
      choice = json['choice'] as int?,
      machineChoice = json['machine_choice'] as int?,
      correct = json['correct'] as int?,
      explanation = json['explanation'] as String?;

  final String prompt;
  final List<String> options;
  final int? choice;
  final int? machineChoice;
  final int? correct;
  final String? explanation;
}

class FootballQuizPlayer {
  FootballQuizPlayer.fromJson(Map<String, dynamic> json)
    : profile = FriendProfile.fromMap(json),
      isMachine = json['is_machine'] == true,
      status = json['status'] as String,
      score = json['score'] as int?,
      xp = json['xp'] as int? ?? 0;

  final FriendProfile profile;
  final bool isMachine;
  final String status;
  final int? score;
  final int xp;
}

class FootballQuizGame {
  FootballQuizGame.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      hostId = json['created_by'] as String,
      viewerId = json['me'] as String,
      status = json['status'] as String,
      isMachine = json['is_machine'] == true,
      totalQuestions = json['total_questions'] as int? ?? questionCount,
      isSuddenDeath = json['sudden_death'] == true,
      tiedScore = json['tied_score'] as int?,
      createdAt = DateTime.parse(json['created_at'] as String),
      expiresAt = DateTime.parse(json['expires_at'] as String),
      closedAt = DateTime.tryParse(json['closed_at'] as String? ?? ''),
      players = [
        for (final player in json['players'] as List)
          FootballQuizPlayer.fromJson(player as Map<String, dynamic>),
      ],
      answered = json['answered'] as int? ?? 0,
      question = switch (json['question']) {
        final Map<String, dynamic> value => FootballQuizQuestion.fromJson(
          value,
        ),
        _ => null,
      },
      review = [
        for (final item in json['review'] as List? ?? const [])
          FootballQuizQuestion.fromJson(item as Map<String, dynamic>),
      ],
      turns = [
        for (final item in json['turns'] as List? ?? const [])
          FootballQuizQuestion.fromJson(item as Map<String, dynamic>),
      ];

  static const questionCount = 5;
  static const maxFriends = 7;

  final String id;
  final String hostId;
  final String viewerId;
  final String status;
  final bool isMachine;
  final int totalQuestions;
  final bool isSuddenDeath;
  final int? tiedScore;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? closedAt;
  final List<FootballQuizPlayer> players;
  final int answered;
  final FootballQuizQuestion? question;
  final List<FootballQuizQuestion> review;
  final List<FootballQuizQuestion> turns;

  FootballQuizPlayer get me =>
      players.firstWhere((player) => !player.isMachine && player.profile.id == viewerId);
  List<FootballQuizPlayer> get others => [
    for (final player in players)
      if (player.isMachine || player.profile.id != viewerId) player,
  ];
  FootballQuizPlayer? get machinePlayer =>
      players.where((player) => player.isMachine).firstOrNull;
  FootballQuizPlayer? get host =>
      players.where((player) => !player.isMachine && player.profile.id == hostId).firstOrNull;
  List<FootballQuizQuestion> get revealedTurns =>
      turns.isNotEmpty ? turns : review;
  int myScoreUpTo(int shown) => revealedTurns
      .take(shown)
      .where((q) => q.choice != null && q.choice == q.correct)
      .length;
  int machineScoreUpTo(int shown) => revealedTurns
      .take(shown)
      .where((q) => q.machineChoice != null && q.machineChoice == q.correct)
      .length;
  int placeOf(FootballQuizPlayer player) {
    final score = player.score;
    if (score == null) return players.length;
    return players.where((p) => (p.score ?? -1) > score).length + 1;
  }
  bool get isOpen => status == 'open';
  bool get isFinished => status == 'finished';
  bool get needsAction =>
      isOpen && (me.status == 'invited' || me.status == 'playing');

  /// The server orders finished participants by score.
  int? get bestScore => players.firstOrNull?.score;
  bool get isWinner =>
      isFinished &&
      me.score != null &&
      me.score == bestScore &&
      players.where((player) => player.score == bestScore).length == 1;
  bool get isTied =>
      isFinished && me.score != null && me.score == bestScore && !isWinner;
}

class FootballQuizFriend {
  FootballQuizFriend.fromJson(Map<String, dynamic> json)
    : profile = FriendProfile.fromMap(json),
      isHere = json['is_here'] == true;

  final FriendProfile profile;
  final bool isHere;
}

class FootballQuizOptions {
  FootballQuizOptions.fromJson(Map<String, dynamic> json)
    : hours = json['hours'] as int,
      machineLeft = json['machine_left'] as int?,
      friends = [
        for (final item in json['friends'] as List)
          FootballQuizFriend.fromJson(item as Map<String, dynamic>),
      ];

  final int hours;
  final int? machineLeft;
  final List<FootballQuizFriend> friends;
}
