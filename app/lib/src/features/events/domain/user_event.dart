import 'package:flutter/foundation.dart';

import 'package:tipsterino/src/features/badges/domain/badge.dart';

const Object _readAtNotProvided = Object();
const Object _codeNotProvided = Object();

@immutable
class UserEvent {
  const UserEvent({
    required this.id,
    required this.type,
    required this.code,
    required this.amount,
    required this.payload,
    required this.createdAt,
    required this.readAt,
  });

  final String id;
  final String type;
  final String? code;
  final int? amount;
  final Map<String, dynamic>? payload;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  bool get isTicketSettled => type == 'ticket_settled';

  /// The settled ticket this event is about.
  String? get ticketId {
    final id = payload?['ticket_id'];
    return isTicketSettled && id is String ? id : null;
  }

  /// The challenge this event is about.
  String? get challengeId {
    final id = payload?['challenge_id'];
    return type == 'challenge' && id is String ? id : null;
  }

  /// About the user's team, now or then.
  bool get isTeam => type == 'team';

  /// About a round or a game against the machine.
  bool get isMachine => type == 'machine';

  /// The game on chosen matches this event is about. Null for the weekly round.
  String? get machineGameId {
    final id = payload?['game_id'];
    return isMachine && id is String ? id : null;
  }

  /// The penalty duel this event is about.
  String? get penaltyId {
    final id = payload?['duel_id'];
    return type == 'penalty' && id is String ? id : null;
  }

  /// The quiz of piles this event is about.
  String? get moreLessId {
    final id = payload?['game_id'];
    return type == 'more_less' && id is String ? id : null;
  }

  String? get footballQuizId {
    final id = payload?['game_id'];
    return type == 'football_quiz' && id is String ? id : null;
  }

  /// The game of football cards this event is about.
  String? get cardBattleId {
    final id = payload?['battle_id'];
    return type == 'card_battle' && id is String ? id : null;
  }

  /// The cup this event is about. Null for one that was called off, which cannot
  /// be opened any more.
  String? get cupId {
    final id = payload?['cup_id'];
    return type == 'cup' && code != 'called_off' && id is String ? id : null;
  }

  /// The player who has just registered. Only admins get such an event.
  String? get newPlayerId => _newPlayer('user_id');

  String? get newPlayerName => _newPlayer('nickname');

  String? _newPlayer(String key) {
    final value = payload?[key];
    return type == 'new_player' && value is String ? value : null;
  }

  /// The title of the completed task, stored with the event in both languages.
  String? taskTitle(String languageCode) {
    if (type != 'task_completed') return null;
    final title = payload?['title_$languageCode'] ?? payload?['title_en'];
    return title is String ? title : null;
  }

  /// The badge this event is about.
  BadgeCode? get badge =>
      type == 'badge_earned' ? BadgeCode.tryParse(code) : null;

  /// Whether this version of the app has a text for it. The server may already
  /// send events of a newer version to a page that was left open; those are not
  /// shown or counted, and wait unread for the reload.
  bool get isKnown => switch (type) {
    'tippcoin_credit' => const {
      'signup_bonus',
      'daily_bonus',
      'adjustment',
    }.contains(code),
    'tippcoin_debit' => code == 'adjustment',
    'ticket_settled' => const {'won', 'lost', 'refunded'}.contains(code),
    'badge_earned' => badge != null,
    'medal' => const {'week', 'month'}.contains(code),
    'level_up' => amount != null,
    'new_player' => newPlayerId != null && newPlayerName != null,
    'task_completed' => taskTitle('en') != null,
    'cup' => const {
      'invited',
      'started',
      'won',
      'over',
      'called_off',
    }.contains(code),
    'penalty' || 'more_less' || 'football_quiz' =>
      (penaltyId ?? moreLessId ?? footballQuizId) != null &&
          const {
            'invited',
            'invited_live',
            'won',
            'lost',
            'draw',
            'expired',
          }.contains(code),
    'card_battle' =>
      cardBattleId != null &&
          const {
            'invited',
            'invited_live',
            'your_turn',
            'won',
            'lost',
            'declined',
            'expired',
          }.contains(code),
    'challenge' || 'team' || 'machine' || 'tip_reactions' => true,
    _ => false,
  };

  factory UserEvent.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    if (id == null) {
      throw StateError('Missing id in UserEvent payload');
    }

    final type = map['type'];
    if (type == null) {
      throw StateError('Missing type in UserEvent payload');
    }

    final createdAtValue = map['created_at'];
    final createdAt = _parseDateTime(createdAtValue, 'created_at');

    final readAtValue = map['read_at'];
    final readAt = _tryParseDateTime(readAtValue);

    return UserEvent(
      id: id.toString(),
      type: type.toString(),
      code: _parseCode(map['code']),
      amount: _parseAmount(map['amount']),
      payload: _normalizePayload(map['payload']),
      createdAt: createdAt,
      readAt: readAt,
    );
  }

  UserEvent copyWith({
    String? id,
    String? type,
    Object? code = _codeNotProvided,
    int? amount,
    Map<String, dynamic>? payload,
    DateTime? createdAt,
    Object? readAt = _readAtNotProvided,
  }) {
    final DateTime? readAtValue = identical(readAt, _readAtNotProvided)
        ? this.readAt
        : readAt as DateTime?;
    final String? codeValue = identical(code, _codeNotProvided)
        ? this.code
        : code as String?;
    return UserEvent(
      id: id ?? this.id,
      type: type ?? this.type,
      code: codeValue,
      amount: amount ?? this.amount,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAtValue,
    );
  }

  static int? _parseAmount(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static DateTime _parseDateTime(Object? value, String fieldName) {
    final parsed = _tryParseDateTime(value);
    if (parsed == null) {
      throw StateError('Missing or invalid $fieldName in UserEvent payload');
    }
    return parsed;
  }

  static DateTime? _tryParseDateTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value);
    }
    return null;
  }

  static Map<String, dynamic>? _normalizePayload(Object? value) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return null;
  }

  static String? _parseCode(Object? value) {
    if (value == null) return null;
    final code = value.toString();
    if (code.isEmpty) return null;
    return code;
  }
}
