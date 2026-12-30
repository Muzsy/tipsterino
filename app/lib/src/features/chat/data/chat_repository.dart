import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:tipsterino/src/core/clients/live_query.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';

import '../domain/chat_exception.dart';
import '../domain/chat_message.dart';

/// 1:1 direct messaging repository backed by Supabase.
///
/// Uses the `messages` table with realtime subscriptions to deliver
/// a live conversation stream between two authenticated profiles.
class ChatRepository {
  ChatRepository(this._config);

  static const _latestReceivedLimit = 200;

  /// The newest ones; the server gives no more at once.
  static const _conversationLimit = 1000;

  final SupabaseConfiguration _config;

  /// Watches the 1:1 conversation between [currentUserId] and [otherUserId].
  ///
  /// Returns an empty stream if either ID is empty.
  /// Oldest first. A lost connection is replaced, and what was missed is loaded.
  Stream<List<ChatMessage>> watchConversation({
    required String currentUserId,
    required String otherUserId,
  }) {
    if (currentUserId.isEmpty || otherUserId.isEmpty) {
      return Stream.value(const <ChatMessage>[]);
    }

    final client = _config.client;
    if (client == null) {
      return Stream.value(const <ChatMessage>[]);
    }

    // Only the two of them can read these rows.
    final between =
        'and(sender_id.eq.$currentUserId,receiver_id.eq.$otherUserId),'
        'and(sender_id.eq.$otherUserId,receiver_id.eq.$currentUserId)';
    return watchUserRows(
      client,
      table: 'messages',
      userColumns: const ['sender_id', 'receiver_id'],
      userId: otherUserId,
      fetch: () async {
        final rows = await client
            .from('messages')
            .select()
            .or(between)
            .order('created_at', ascending: false)
            .limit(_conversationLimit);
        return [for (final row in rows.reversed) ChatMessage.fromMap(row)];
      },
    );
  }

  /// Watches the number of unread messages by sender.
  Stream<Map<String, int>> watchUnreadCounts(String currentUserId) {
    final client = _config.client;
    if (client == null) return Stream.value(const {});

    return watchUserRows(
      client,
      table: 'messages',
      userColumns: const ['receiver_id'],
      userId: currentUserId,
      fetch: () async {
        final rows = await client.rpc<List<dynamic>>('unread_message_counts');
        return {
          for (final row in rows.cast<Map<String, dynamic>>())
            row['sender_id'] as String: row['unread'] as int,
        };
      },
    );
  }

  /// When the newest message arrived from each sender. Looks back
  /// [_latestReceivedLimit] messages.
  Future<Map<String, DateTime>> fetchLatestReceived(
    String currentUserId,
  ) async {
    final client = _config.client;
    if (client == null) return const {};
    final rows = await client
        .from('messages')
        .select('sender_id, created_at')
        .eq('receiver_id', currentUserId)
        .order('created_at', ascending: false)
        .limit(_latestReceivedLimit);
    final latest = <String, DateTime>{};
    for (final row in rows) {
      latest.putIfAbsent(
        row['sender_id'] as String,
        () => DateTime.parse(row['created_at'] as String),
      );
    }
    return latest;
  }

  /// Sends a trimmed text message from [senderId] to [receiverId].
  ///
  /// Throws [ChatException] on validation failure or on a Supabase error.
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String content,
  }) async {
    final trimmed = content.trim();

    if (trimmed.isEmpty) {
      throw const ChatException('empty');
    }
    if (trimmed.length > 2000) {
      throw const ChatException('too_long');
    }
    if (senderId.isEmpty || receiverId.isEmpty) {
      throw const ChatException('invalid_participants');
    }

    final client = _config.client;
    if (client == null) {
      throw const ChatException('send_failed');
    }

    try {
      await client.from('messages').insert({
        'sender_id': senderId,
        'receiver_id': receiverId,
        'content': trimmed,
      });
    } on sb.PostgrestException catch (error) {
      // RLS only accepts messages between accepted friends.
      if (error.code == '42501') {
        throw const ChatException('not_friends');
      }
      throw ChatException(error.code ?? 'send_failed');
    } catch (_) {
      throw const ChatException('send_failed');
    }
  }

  /// Marks all unread incoming messages from [friendId] to [currentUserId] as read.
  ///
  /// Targets only: receiver_id = currentUserId, sender_id = friendId, read_at is null.
  /// Uses now() as the read timestamp.
  ///
  /// This operation is idempotent — re-running it updates rows that are already
  /// marked read with the same timestamp, causing no functional harm.
  ///
  /// Returns silently (no throw) if the client is unavailable.
  Future<void> markConversationAsRead({
    required String currentUserId,
    required String friendId,
  }) async {
    if (currentUserId.isEmpty || friendId.isEmpty) return;

    final client = _config.client;
    if (client == null) return;

    try {
      await client
          .from('messages')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('receiver_id', currentUserId)
          .eq('sender_id', friendId)
          .isFilter('read_at', null);
    } catch (_) {
      // Silently ignore errors — read marking is best-effort.
    }
  }
}
