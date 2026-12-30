import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/challenges/domain/challenge.dart';

import '../domain/cup.dart';

/// What the server answered to starting a cup: the cup, or why there is none.
typedef CupAnswer = ({Cup? cup, String? refusal});

abstract class CupsRepository {
  /// Open invitations, unfinished cups and the last finished ones.
  Future<List<Cup>> fetchCups();

  /// Null for somebody who does not play in the cup.
  Future<CupRoundTips?> fetchRound(String roundId);

  /// The trophies the user won, the latest first. Null for the signed-in user.
  Future<List<CupTrophy>> fetchWins(String? userId);

  /// Repeating the call with the same [requestId] is safe.
  Future<CupAnswer> create({
    required String requestId,
    required String name,
    required CupTrophy trophy,
    required CupRhythm rhythm,
    required int length,
  });

  /// Whether to tell now that organising is free only in the beta. True once for
  /// a user.
  Future<bool> takeBetaPerkNotice();

  /// Starts the next edition with the same players invited.
  Future<CupAnswer> repeat(String cupId);

  /// The answer is a code: invited, unavailable or closed.
  Future<String> invite(String cupId, String userId);

  /// The answer is a code: joined, member, declined, full, closed or invalid.
  Future<String> answerInvitation(String cupId, {required bool accept});

  /// Joins with the code of a link. Without a cup only the code of the answer.
  Future<({String status, String? cupId})> join(String code);

  Future<void> leave(String cupId);

  /// The answer is a code: saved, closed or not_found.
  Future<String> submitTips(String roundId, ChallengeTips tips);
}

class SupabaseCupsRepository implements CupsRepository {
  const SupabaseCupsRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  Future<T> _call<T>(String function, [Map<String, dynamic>? params]) =>
      _client.rpc<T>(function, params: params).timeout(_timeout);

  @override
  Future<List<Cup>> fetchCups() async => [
    for (final row in await _call<List<dynamic>>('list_cups'))
      Cup.fromMap(row as Map<String, dynamic>),
  ];

  @override
  Future<CupRoundTips?> fetchRound(String roundId) async {
    final row = await _call<Map<String, dynamic>?>('get_cup_round', {
      'p_round_id': roundId,
    });
    return row == null ? null : CupRoundTips.fromMap(row);
  }

  @override
  Future<List<CupTrophy>> fetchWins(String? userId) async => [
    for (final row in await _call<List<dynamic>>('get_cup_wins', {
      'p_user_id': userId,
    }))
      CupTrophy.parse((row as Map<String, dynamic>)['trophy']),
  ];

  static CupAnswer _answer(Map<String, dynamic> map) => (
    cup: switch (map['cup']) {
      final Map<String, dynamic> cup => Cup.fromMap(cup),
      _ => null,
    },
    refusal: map['reason'] as String?,
  );

  @override
  Future<CupAnswer> create({
    required String requestId,
    required String name,
    required CupTrophy trophy,
    required CupRhythm rhythm,
    required int length,
  }) async => _answer(
    await _call('create_cup', {
      'p_request_id': requestId,
      'p_name': name,
      'p_trophy': trophy.number,
      'p_rhythm': rhythm.name,
      'p_length': length,
    }),
  );

  @override
  Future<bool> takeBetaPerkNotice() => _call('take_beta_perk_notice');

  @override
  Future<CupAnswer> repeat(String cupId) async =>
      _answer(await _call('repeat_cup', {'p_cup_id': cupId}));

  @override
  Future<String> invite(String cupId, String userId) =>
      _call('invite_to_cup', {'p_cup_id': cupId, 'p_user_id': userId});

  @override
  Future<String> answerInvitation(String cupId, {required bool accept}) =>
      _call('answer_cup_invitation', {'p_cup_id': cupId, 'p_accept': accept});

  @override
  Future<({String status, String? cupId})> join(String code) async {
    final answer = await _call<Map<String, dynamic>>('join_cup', {
      'p_code': code,
    });
    return (
      status: answer['status'] as String,
      cupId: answer['cup_id'] as String?,
    );
  }

  @override
  Future<void> leave(String cupId) =>
      _call<bool>('leave_cup', {'p_cup_id': cupId});

  @override
  Future<String> submitTips(String roundId, ChallengeTips tips) =>
      _call('submit_cup_tips', {
        'p_round_id': roundId,
        'p_tips': [
          for (final MapEntry(key: id, value: outcome) in tips.entries)
            {'fixture_id': id, 'outcome': outcome.name},
        ],
      });
}
