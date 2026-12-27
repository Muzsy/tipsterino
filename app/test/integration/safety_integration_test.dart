// Blocking, reporting and unread counts against a running Supabase stack.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/safety_integration_test.dart
@Tags(['live-supabase'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/chat/data/chat_repository.dart';
import 'package:tipsterino/src/features/friends/data/friends_repository.dart';
import 'package:tipsterino/src/features/friends/domain/friend_operation_exception.dart';
import 'package:tipsterino/src/features/friends/domain/friendship.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';

import '../support/live_supabase.dart';

void main() {
  test('a reported and blocked friend disappears on both sides', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final me = await LiveUser.register('safe_a_$runId');
    addTearDown(me.client.dispose);
    final other = await LiveUser.register('safe_b_$runId');
    addTearDown(other.client.dispose);

    final myFriends = FriendsRepository(me.config);
    final otherFriends = FriendsRepository(other.config);
    Future<Iterable<(String, FriendStatus?)>> find() async => [
      for (final player in await myFriends.searchProfiles(
        'safe_b_$runId',
        me.id,
      ))
        (player.profile.id, player.status),
    ];
    // Found by name, without any relationship.
    expect(await find(), [(other.id, null)]);
    await otherFriends.sendFriendRequest(
      currentUserId: other.id,
      targetUserId: me.id,
    );
    await myFriends.respondToFriendRequest(
      currentUserId: me.id,
      requesterId: other.id,
      accept: true,
    );
    expect(await find(), [(other.id, FriendStatus.accepted)]);

    // The count follows new messages.
    final counts = ChatRepository(me.config).watchUnreadCounts(me.id);
    final sawMessage = expectLater(
      counts,
      emitsThrough(containsPair(other.id, greaterThan(0))),
    );
    for (var i = 0; i < 3; i++) {
      await ChatRepository(
        other.config,
      ).sendMessage(senderId: other.id, receiverId: me.id, content: 'rude $i');
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    await sawMessage;
    expect(
      await ChatRepository(me.config).fetchLatestReceived(me.id),
      contains(other.id),
    );

    final safety = SupabaseSafetyRepository(me.client);
    final message = await me.client
        .from('messages')
        .select('id')
        .eq('content', 'rude 0')
        .single();
    Future<ReportResult> report() => safety.report(
      target: ReportTarget.message,
      targetId: message['id'] as String,
      reason: ReportReason.offensive,
    );
    expect(await report(), ReportResult.reported);
    expect(await report(), ReportResult.duplicate);

    await safety.blockUser(other.id);
    expect((await safety.fetchBlockedUsers()).single.id, other.id);
    expect(await find(), isEmpty);
    expect(await myFriends.fetchProfile(other.id), isNull);
    expect(await otherFriends.fetchProfile(me.id), isNull);
    expect(await otherFriends.watchAcceptedFriends(other.id).first, isEmpty);
    await expectLater(
      otherFriends.sendFriendRequest(
        currentUserId: other.id,
        targetUserId: me.id,
      ),
      throwsA(isA<FriendOperationException>()),
    );

    await safety.unblockUser(other.id);
    expect((await otherFriends.fetchProfile(me.id))?.id, me.id);
  });
}
