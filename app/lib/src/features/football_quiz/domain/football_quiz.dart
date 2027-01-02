import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

class FootballQuizQuestion {
  FootballQuizQuestion.fromJson(Map<String, dynamic> json)
    : prompt = json['prompt'] as String,
      options = List<String>.from(json['options'] as List),
      choice = json['choice'] as int?,
      correct = json['correct'] as int?,
      explanation = json['explanation'] as String?;

  final String prompt;
  final List<String> options;
  final int? choice;
  final int? correct;
  final String? explanation;
}

class FootballQuizPlayer {
  FootballQuizPlayer.fromJson(Map<String, dynamic> json)
    : profile = FriendProfile.fromMap(json),
      status = json['status'] as String,
      score = json['score'] as int?,
      xp = json['xp'] as int? ?? 0;

  final FriendProfile profile;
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
      ];

  static const questionCount = 5;
  static const maxFriends = 7;

  final String id;
  final String hostId;
  final String viewerId;
  final String status;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? closedAt;
  final List<FootballQuizPlayer> players;
  final int answered;
  final FootballQuizQuestion? question;
  final List<FootballQuizQuestion> review;

  FootballQuizPlayer get me =>
      players.firstWhere((player) => player.profile.id == viewerId);
  FootballQuizPlayer? get host =>
      players.where((player) => player.profile.id == hostId).firstOrNull;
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
      friends = [
        for (final item in json['friends'] as List)
          FootballQuizFriend.fromJson(item as Map<String, dynamic>),
      ];

  final int hours;
  final List<FootballQuizFriend> friends;
}
