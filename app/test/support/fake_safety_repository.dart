import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';

class FakeSafetyRepository implements SafetyRepository {
  List<FriendProfile> users = [];
  final blocked = <String>[];

  /// "target id reason note" of every report.
  final reports = <String>[];
  ReportResult reportResult = ReportResult.reported;

  @override
  Future<void> blockUser(String userId) async => blocked.add(userId);

  @override
  Future<void> unblockUser(String userId) async =>
      users = users.where((user) => user.id != userId).toList();

  @override
  Future<List<FriendProfile>> fetchBlockedUsers() async => users;

  @override
  Future<ReportResult> report({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  }) async {
    reports.add('${target.name} $targetId ${reason.value} $note');
    return reportResult;
  }
}
