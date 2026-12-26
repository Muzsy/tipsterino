import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/invites/data/invites_repository.dart';
import 'package:tipsterino/src/features/invites/domain/invite.dart';

class FakeInvitesRepository implements InvitesRepository {
  String code = 'abcdefghij';
  FriendProfile? inviter = const FriendProfile(
    id: '',
    nickname: 'Zsófi',
    avatarKey: 'owl',
  );
  RedeemResult? result = RedeemResult.requested;
  final redeemed = <String>[];
  bool fails = false;

  @override
  Future<String> fetchCode() async {
    if (fails) throw Exception('offline');
    return code;
  }

  @override
  Future<String> replaceCode() async => code = 'kmnpqrstuv';

  @override
  Future<FriendProfile?> fetchInviter(String code) async {
    if (fails) throw Exception('offline');
    return inviter;
  }

  @override
  Future<RedeemResult?> redeem(String code) async {
    redeemed.add(code);
    return result;
  }
}
