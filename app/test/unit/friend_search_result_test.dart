import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/src/features/friends/domain/friendship.dart';

void main() {
  FriendSearchResult result(FriendStatus? status, {bool isRequester = false}) {
    return FriendSearchResult(
      profile: const FriendProfile(id: 'other', nickname: 'other'),
      status: status,
      isRequester: isRequester,
    );
  }

  group('FriendSearchResult.canSendRequest', () {
    test('is true without a relationship', () {
      expect(result(null).canSendRequest, isTrue);
    });

    test('is false for a requester who was rejected', () {
      expect(
        result(FriendStatus.rejected, isRequester: true).canSendRequest,
        isFalse,
      );
    });

    test('is true for the user who rejected the request', () {
      expect(result(FriendStatus.rejected).canSendRequest, isTrue);
    });

    test('is false for an accepted friend', () {
      expect(result(FriendStatus.accepted).canSendRequest, isFalse);
    });
  });
}
