import 'dart:async';

import 'package:tipsterino/src/features/teams/data/team_chat_repository.dart';
import 'package:tipsterino/src/features/teams/domain/team_message.dart';

/// An entry of the answer of `get_team_messages`.
TeamChatEntry testChatEntry(
  int seq, {
  String kind = 'user',
  String? from = 'Zsófi',
  String? content,
  int? readBy,
  Map<String, dynamic>? data,
}) => TeamChatEntry.fromMap({
  'id': 'id$seq',
  'seq': seq,
  'kind': kind,
  'created_at': '2030-01-10T12:00:00+00:00',
  'user_id': from,
  'nickname': from,
  'avatar_key': 'owl',
  'is_me': from == 'Me',
  'content': content,
  'is_deleted': kind == 'user' && content == null,
  'read_by': readBy,
  'data': data,
})!;

class FakeTeamChatRepository implements TeamChatRepository {
  /// Newest first.
  List<TeamChatEntry> latest = [];
  List<TeamChatEntry> older = [];
  int unread = 0;
  String? refusal;
  bool fails = false;

  final sent = <String>[];
  final deleted = <String>[];
  final read = <int>[];
  final _changes = StreamController<void>.broadcast();

  void change() => _changes.add(null);

  Stream<T> _watch<T>(T Function() value) async* {
    if (fails) throw Exception('offline');
    yield value();
    yield* _changes.stream.map((_) => value());
  }

  @override
  Stream<List<TeamChatEntry>> watchLatest(String teamId) =>
      _watch(() => latest);

  @override
  Future<List<TeamChatEntry>> fetchBefore(int seq) async =>
      older.where((entry) => entry.seq < seq).toList();

  @override
  Stream<int> watchUnread(String teamId) => _watch(() => unread);

  @override
  Future<void> markRead(int seq) async {
    read.add(seq);
    unread = 0;
  }

  @override
  Future<String?> send(String content) async {
    if (fails) throw Exception('offline');
    if (refusal == null) sent.add(content);
    return refusal;
  }

  @override
  Future<bool> delete(String messageId) async {
    deleted.add(messageId);
    return true;
  }
}
