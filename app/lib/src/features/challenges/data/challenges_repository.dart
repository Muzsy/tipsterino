import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/challenge.dart';

abstract class ChallengesRepository {
  /// The newest open or closed challenges of the user.
  Future<List<Challenge>> fetchAll({required bool closed});

  /// Null when the user has no such challenge.
  Future<Challenge?> fetch(String id);

  /// Repeating the call with the same [requestId] is safe: it gives the
  /// challenge that the first one created.
  Future<ChallengeAnswer> create({
    required String requestId,
    required String friendId,
    required ChallengeTips tips,
  });

  /// How many challenges the user can still start today.
  Future<int> fetchLeft();

  /// The friends who declined so often that they cannot be challenged today.
  Future<Set<String>> fetchDeclinedToday();

  /// The first tips of the invited user accept the challenge.
  Future<ChallengeAnswer> submitTips(String id, ChallengeTips tips);

  /// Whether the challenge could still be declined.
  Future<bool> decline(String id);
}

class SupabaseChallengesRepository implements ChallengesRepository {
  const SupabaseChallengesRepository(this._client);

  /// The most the server gives at once.
  static const _listLimit = 100;
  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<List<Challenge>> fetchAll({required bool closed}) async {
    final rows = await _client.rpc<List<dynamic>>(
      'list_challenges',
      params: {'p_closed': closed, 'p_limit': _listLimit},
    );
    return [
      for (final row in rows) Challenge.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<Challenge?> fetch(String id) async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'get_challenge',
      params: {'p_challenge_id': id},
    );
    return row == null ? null : Challenge.fromMap(row);
  }

  @override
  Future<ChallengeAnswer> create({
    required String requestId,
    required String friendId,
    required ChallengeTips tips,
  }) => _send('create_challenge', {
    'p_request_id': requestId,
    'p_friend_id': friendId,
    'p_tips': _toJson(tips),
  });

  @override
  Future<int> fetchLeft() =>
      _client.rpc<int>('get_challenges_left').timeout(_timeout);

  @override
  Future<Set<String>> fetchDeclinedToday() async =>
      (await _client
              .rpc<List<dynamic>>('get_friends_declined_today')
              .timeout(_timeout))
          .cast<String>()
          .toSet();

  @override
  Future<ChallengeAnswer> submitTips(String id, ChallengeTips tips) => _send(
    'submit_challenge_tips',
    {'p_challenge_id': id, 'p_tips': _toJson(tips)},
  );

  @override
  Future<bool> decline(String id) => _client
      .rpc<bool>('decline_challenge', params: {'p_challenge_id': id})
      .timeout(_timeout);

  Future<ChallengeAnswer> _send(
    String function,
    Map<String, dynamic> params,
  ) async => ChallengeAnswer.fromMap(
    await _client
        .rpc<Map<String, dynamic>>(function, params: params)
        .timeout(_timeout),
  );

  static List<Map<String, dynamic>> _toJson(ChallengeTips tips) => [
    for (final MapEntry(:key, :value) in tips.entries)
      {'fixture_id': key, 'outcome': value.name},
  ];
}
