import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/profile/data/profile_repository.dart';
import 'package:tipsterino/src/features/profile/domain/user_profile.dart';

UserProfile testProfile({
  String id = 'me',
  ProfileRelation relation = ProfileRelation.self,
  bool isPrivate = false,
  TicketStats? stats = const TicketStats(),
  int? level,
}) => UserProfile(
  profile: FriendProfile(id: id, nickname: 'nick_$id', avatarKey: 'neutral'),
  relation: relation,
  isPrivate: isPrivate,
  stats: stats,
  level: level,
);

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.profile]);

  UserProfile? profile;
  bool fails = false;
  final avatars = <String>[];

  @override
  Future<UserProfile?> fetch(String? userId) async {
    if (fails) throw Exception('offline');
    return profile;
  }

  @override
  Future<void> setPrivate({required bool isPrivate}) async {
    if (fails) throw Exception('offline');
    profile = testProfile(isPrivate: isPrivate);
  }

  @override
  Future<void> setAvatar(String avatarKey) async => avatars.add(avatarKey);
}
