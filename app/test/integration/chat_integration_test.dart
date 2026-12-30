// Friends + chat integration tests against a running Supabase stack, with real
// RLS and realtime. Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/chat_integration_test.dart
// with SUPABASE_URL and SUPABASE_ANON_KEY in app/.env, or with
// --dart-define=IT_SUPABASE_URL=... --dart-define=IT_SUPABASE_ANON_KEY=...
//
// Every run registers new users. Use a disposable stack: messages cannot be
// deleted by users, so the test data stays in the database.
@Tags(['live-supabase'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/chat/data/chat_repository.dart';
import 'package:tipsterino/src/features/chat/domain/chat_exception.dart';
import 'package:tipsterino/src/features/chat/domain/chat_message.dart';
import 'package:tipsterino/src/features/friends/data/friends_repository.dart';
import 'package:tipsterino/src/features/friends/domain/friend_operation_exception.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';

import '../support/live_supabase.dart';

Matcher _throwsPostgrest(String code) => throwsA(
  isA<PostgrestException>().having((e) => e.code, 'code', code),
);

Matcher _throwsChat(String code) =>
    throwsA(isA<ChatException>().having((e) => e.code, 'code', code));

Matcher _throwsFriend(String code) => throwsA(
  isA<FriendOperationException>().having((e) => e.code, 'code', code),
);

void main() {
  late LiveUser userA;
  late LiveUser userB;
  late LiveUser outsider;

  setUpAll(() async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    userA = await LiveUser.register('chat_a_$runId');
    userB = await LiveUser.register('chat_b_$runId');
    outsider = await LiveUser.register('chat_c_$runId');
  });

  tearDownAll(() async {
    await userA.client.dispose();
    await userB.client.dispose();
    await outsider.client.dispose();
  });

  Future<void> removeFriendship() async {
    // The addressee may delete the row in any state, so try as both users.
    for (final user in [userA, userB]) {
      await user.client.from('friends').delete().or(
        'and(user_id.eq.${userA.id},friend_id.eq.${userB.id}),'
        'and(user_id.eq.${userB.id},friend_id.eq.${userA.id})',
      );
    }
  }

  Future<void> makeFriends() async {
    await FriendsRepository(userA.config).sendFriendRequest(
      currentUserId: userA.id,
      targetUserId: userB.id,
    );
    await FriendsRepository(userB.config).respondToFriendRequest(
      currentUserId: userB.id,
      requesterId: userA.id,
      accept: true,
    );
  }

  group('Friends', () {
    late FriendsRepository repoA;
    late FriendsRepository repoB;

    setUp(() {
      repoA = FriendsRepository(userA.config);
      repoB = FriendsRepository(userB.config);
    });
    tearDown(removeFriendship);

    test('request and accept make both users friends', () async {
      await makeFriends();

      final friendsOfA = await repoA.watchAcceptedFriends(userA.id).first;
      final friendsOfB = await repoB.watchAcceptedFriends(userB.id).first;

      expect(friendsOfA.map((f) => f.otherUserId), [userB.id]);
      expect(friendsOfB.map((f) => f.otherUserId), [userA.id]);
    });

    test('requester cannot accept the own request', () async {
      await repoA.sendFriendRequest(
        currentUserId: userA.id,
        targetUserId: userB.id,
      );

      final updated = await userA.client
          .from('friends')
          .update({'status': 'accepted'})
          .eq('user_id', userA.id)
          .eq('friend_id', userB.id)
          .select();

      expect(updated, isEmpty);
    });

    test('request cannot be created as accepted', () async {
      await expectLater(
        userA.client.from('friends').insert({
          'user_id': userA.id,
          'friend_id': userB.id,
          'status': 'accepted',
        }),
        _throwsPostgrest('42501'),
      );
    });

    test('the reverse pair cannot be created', () async {
      await repoA.sendFriendRequest(
        currentUserId: userA.id,
        targetUserId: userB.id,
      );

      await expectLater(
        repoB.sendFriendRequest(
          currentUserId: userB.id,
          targetUserId: userA.id,
        ),
        _throwsFriend('incoming_exists'),
      );
      await expectLater(
        userB.client.from('friends').insert({
          'user_id': userB.id,
          'friend_id': userA.id,
          'status': 'pending',
        }),
        _throwsPostgrest('23505'),
      );
    });

    test('after a rejection only the other side can ask again', () async {
      await repoA.sendFriendRequest(
        currentUserId: userA.id,
        targetUserId: userB.id,
      );
      await repoB.respondToFriendRequest(
        currentUserId: userB.id,
        requesterId: userA.id,
        accept: false,
      );

      await expectLater(
        repoA.sendFriendRequest(
          currentUserId: userA.id,
          targetUserId: userB.id,
        ),
        _throwsFriend('request_exists'),
      );

      await repoB.sendFriendRequest(
        currentUserId: userB.id,
        targetUserId: userA.id,
      );
      final requests = await repoA.watchPendingRequests(userA.id).first;
      expect(requests.single.status, FriendStatus.pending);
      expect(requests.single.isRequester, isFalse);
    });
  });

  group('Chat without friendship', () {
    test('message is refused', () async {
      await expectLater(
        ChatRepository(userA.config).sendMessage(
          senderId: userA.id,
          receiverId: outsider.id,
          content: 'hello stranger',
        ),
        _throwsChat('not_friends'),
      );
    });
  });

  group('Chat between friends', () {
    late ChatRepository chatA;
    late ChatRepository chatB;

    setUpAll(makeFriends);
    tearDownAll(removeFriendship);
    setUp(() {
      chatA = ChatRepository(userA.config);
      chatB = ChatRepository(userB.config);
    });

    Future<void> sendFromA(String content) => chatA.sendMessage(
      senderId: userA.id,
      receiverId: userB.id,
      content: content,
    );

    test('receiver gets the message, outsider does not', () async {
      await sendFromA('for B only');

      final conversation = await chatB
          .watchConversation(currentUserId: userB.id, otherUserId: userA.id)
          .first;
      expect(conversation.map((m) => m.content), contains('for B only'));

      expect(await outsider.client.from('messages').select(), isEmpty);
    });

    test('markConversationAsRead sets read_at', () async {
      await sendFromA('read me');

      await chatB.markConversationAsRead(
        currentUserId: userB.id,
        friendId: userA.id,
      );

      final rows = await userA.client
          .from('messages')
          .select('read_at')
          .eq('content', 'read me');
      expect(rows.single['read_at'], isNotNull);
    });

    test('receiver cannot edit or delete the message', () async {
      await sendFromA('original');

      await expectLater(
        userB.client
            .from('messages')
            .update({'content': 'edited'})
            .eq('content', 'original'),
        _throwsPostgrest('42501'),
      );
      await expectLater(
        userB.client.from('messages').delete().eq('content', 'original'),
        _throwsPostgrest('42501'),
      );
    });

    test('new messages arrive over realtime', () async {
      final received = Completer<ChatMessage>();
      final subscription = chatB
          .watchConversation(currentUserId: userB.id, otherUserId: userA.id)
          .listen((messages) {
            final pings = messages.where((m) => m.content.startsWith('ping'));
            if (pings.isNotEmpty && !received.isCompleted) {
              received.complete(pings.first);
            }
          }, onError: received.completeError);
      addTearDown(subscription.cancel);

      // The server starts to forward changes some time after the channel is
      // joined, so keep sending until one arrives.
      for (var i = 0; i < 20 && !received.isCompleted; i++) {
        await sendFromA('ping $i');
        await Future.any([
          received.future,
          Future<void>.delayed(const Duration(seconds: 1)),
        ]);
      }

      expect(received.isCompleted, isTrue, reason: 'No realtime event in 20 s');
      expect((await received.future).senderId, userA.id);
    });

    test('the sender sees over realtime that it was read', () async {
      await sendFromA('tick');
      final isRead = Completer<void>();
      final subscription = chatA
          .watchConversation(currentUserId: userA.id, otherUserId: userB.id)
          .listen((messages) {
            final ticks = messages.where((m) => m.content.startsWith('tick'));
            if (ticks.any((m) => m.readAt != null) && !isRead.isCompleted) {
              isRead.complete();
            }
          }, onError: isRead.completeError);
      addTearDown(subscription.cancel);

      // As above, the first changes may be missed.
      for (var i = 0; i < 20 && !isRead.isCompleted; i++) {
        await sendFromA('tick $i');
        await chatB.markConversationAsRead(
          currentUserId: userB.id,
          friendId: userA.id,
        );
        await Future.any([
          isRead.future,
          Future<void>.delayed(const Duration(seconds: 1)),
        ]);
      }
      expect(isRead.isCompleted, isTrue, reason: 'Not told within 20 s');
    });

    test('database rejects messages longer than 2000 characters', () async {
      await expectLater(
        userA.client.from('messages').insert({
          'sender_id': userA.id,
          'receiver_id': userB.id,
          'content': 'x' * 2001,
        }),
        _throwsPostgrest('23514'),
      );
    });
  });
}
