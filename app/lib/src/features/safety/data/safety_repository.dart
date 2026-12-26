import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

enum ReportTarget {
  message('message'),
  profile('profile'),
  teamMessage('team_message'),

  /// The name of the user's team.
  team('team');

  const ReportTarget(this.value);

  /// Name in the database.
  final String value;
}

enum ReportReason {
  spam('spam'),
  offensive('offensive'),
  offTopic('off_topic'),
  other('other');

  const ReportReason(this.value);

  /// Name in the database.
  final String value;
}

enum ReportResult { reported, duplicate, tooMany }

/// Blocking and reporting other users.
abstract class SafetyRepository {
  Future<void> blockUser(String userId);

  Future<void> unblockUser(String userId);

  /// Users blocked by the signed-in user, latest first.
  Future<List<FriendProfile>> fetchBlockedUsers();

  Future<ReportResult> report({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  });
}

class SupabaseSafetyRepository implements SafetyRepository {
  const SupabaseSafetyRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> blockUser(String userId) =>
      _client.rpc<void>('block_user', params: {'p_user_id': userId});

  @override
  Future<void> unblockUser(String userId) =>
      _client.rpc<void>('unblock_user', params: {'p_user_id': userId});

  @override
  Future<List<FriendProfile>> fetchBlockedUsers() async {
    final rows = await _client.rpc<List<dynamic>>('list_blocked_users');
    return rows
        .cast<Map<String, dynamic>>()
        .map(FriendProfile.fromMap)
        .toList();
  }

  @override
  Future<ReportResult> report({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  }) async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      'report_content',
      params: {
        'p_target_type': target.value,
        'p_target_id': targetId,
        'p_reason': reason.value,
        'p_note': note,
      },
    );
    if (answer['reported'] == true) return ReportResult.reported;
    return switch (answer['reason']) {
      'duplicate' => ReportResult.duplicate,
      'rate_limited' => ReportResult.tooMany,
      final reason => throw StateError('Unknown refusal: $reason'),
    };
  }
}
