import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/core/clients/live_query.dart';

import '../domain/team_message.dart';

/// See docs/core_logic/teams.md.
abstract class TeamChatRepository {
  /// How many entries are given at once.
  static const pageSize = 50;

  /// Later than any message; the server stops at the last one.
  static const allMessages = 9007199254740991;

  /// The latest entries, newest first, again after every change.
  Stream<List<TeamChatEntry>> watchLatest(String teamId);

  /// The entries before [seq], newest first.
  Future<List<TeamChatEntry>> fetchBefore(int seq);

  /// How many messages of others the user has not read yet.
  Stream<int> watchUnread(String teamId);

  /// Everything up to [seq], or with [allMessages] everything there is.
  Future<void> markRead(int seq);

  /// Null when it was sent, otherwise the reason of the server.
  Future<String?> send(String content);

  /// Only for the captain. Whether it was done.
  Future<bool> delete(String messageId);
}

class SupabaseTeamChatRepository implements TeamChatRepository {
  const SupabaseTeamChatRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  /// While the chat is open, in case the signal of a message gets lost.
  static const _refreshEvery = Duration(seconds: 5);

  final SupabaseClient _client;

  /// The table itself only tells that something changed.
  Stream<T> _watch<T>(
    String teamId,
    Future<T> Function() fetch, {
    Duration? refreshEvery,
  }) => watchUserRows(
    _client,
    table: 'team_messages',
    userColumns: const ['team_id'],
    userId: teamId,
    fetch: fetch,
    refreshEvery: refreshEvery,
  );

  Future<List<TeamChatEntry>> _fetch({int? before}) async {
    final rows = await _client
        .rpc<List<dynamic>>(
          'get_team_messages',
          params: {'p_limit': TeamChatRepository.pageSize, 'p_before': before},
        )
        .timeout(_timeout);
    return [
      for (final row in rows)
        ?TeamChatEntry.fromMap(row as Map<String, dynamic>),
    ];
  }

  @override
  Stream<List<TeamChatEntry>> watchLatest(String teamId) =>
      _watch(teamId, _fetch, refreshEvery: _refreshEvery);

  @override
  Future<List<TeamChatEntry>> fetchBefore(int seq) => _fetch(before: seq);

  @override
  Stream<int> watchUnread(String teamId) =>
      _watch(teamId, () => _client.rpc<int>('unread_team_message_count'));

  @override
  Future<void> markRead(int seq) =>
      _client.rpc<void>('mark_team_chat_read', params: {'p_seq': seq});

  @override
  Future<String?> send(String content) async =>
      (await _client
              .rpc<Map<String, dynamic>>(
                'send_team_message',
                params: {'p_content': content},
              )
              .timeout(_timeout))['reason']
          as String?;

  @override
  Future<bool> delete(String messageId) => _client
      .rpc<bool>('delete_team_message', params: {'p_message_id': messageId})
      .timeout(_timeout);
}
