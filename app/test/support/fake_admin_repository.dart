import 'package:tipsterino/src/features/admin/data/admin_repository.dart';
import 'package:tipsterino/src/features/admin/domain/content_report.dart';
import 'package:tipsterino/src/features/admin/domain/server_setting.dart';
import 'package:tipsterino/src/features/admin/domain/staff_decision.dart';
import 'package:tipsterino/src/features/admin/domain/staff_league.dart';
import 'package:tipsterino/src/features/admin/domain/staff_status.dart';
import 'package:tipsterino/src/features/admin/domain/staff_user.dart';
import 'package:tipsterino/src/features/admin/domain/visit_stats.dart';

class FakeAdminRepository implements AdminRepository {
  StaffStatus status = const StaffStatus(isStaff: true, isAdmin: true);
  List<ContentReport> openReports = [];
  List<ContentReport> closedReports = [];
  List<StaffDecision> decisions = [];
  List<StaffUserSummary> users = [];
  StaffUser? user;
  List<ServerSetting> settings = [];
  List<SettingChange> changes = [];
  List<StaffLeague> leagues = [];

  /// Answer of every change.
  StaffRefusal? refusal;

  final requests = <DecisionRequest>[];

  /// Every other change and every search, as text.
  final calls = <String>[];

  @override
  Future<StaffStatus> fetchStatus() async => status;

  @override
  Future<List<ContentReport>> fetchReports({required bool isOpen}) async =>
      isOpen ? openReports : closedReports;

  @override
  Future<StaffRefusal?> dismissReport(String reportId) async {
    calls.add('dismiss $reportId');
    openReports = [];
    return refusal;
  }

  @override
  Future<StaffRefusal?> decide(DecisionRequest request) async {
    requests.add(request);
    return refusal;
  }

  @override
  Future<List<StaffDecision>> fetchDecisions({
    String? userId,
    bool isOnlyUnsent = false,
  }) async => [
    for (final decision in decisions)
      if (!isOnlyUnsent || decision.notifiedAt == null) decision,
  ];

  @override
  Future<void> markNotified(String decisionId) async =>
      calls.add('notified $decisionId');

  @override
  Future<List<StaffUserSummary>> fetchUsers({
    String query = '',
    bool isOnlySuspended = false,
  }) async {
    calls.add('search "$query" $isOnlySuspended');
    return users;
  }

  @override
  Future<StaffUser?> fetchUser(String userId) async => user;

  @override
  Future<void> setModerator(String userId, {required bool isModerator}) async =>
      calls.add('moderator $userId $isModerator');

  @override
  Future<void> setTester(String userId, {required bool isTester}) async =>
      calls.add('tester $userId $isTester');

  @override
  Future<StaffRefusal?> deleteUser(
    String userId, {
    required String nickname,
  }) async {
    calls.add('delete $userId $nickname');
    return refusal;
  }

  @override
  Future<List<ServerSetting>> fetchSettings() async => settings;

  @override
  Future<StaffRefusal?> changeSetting(String key, int value) async {
    calls.add('set $key $value');
    return refusal;
  }

  @override
  Future<List<SettingChange>> fetchSettingChanges() async => changes;

  @override
  Future<List<StaffLeague>> fetchLeagues() async => leagues;

  @override
  Future<void> setLeague(int leagueId, {required bool isEnabled}) async =>
      calls.add('league $leagueId $isEnabled');

  @override
  Future<VisitStats> fetchVisitStats() async => VisitStats.fromMap({
    'active': 9,
    'weeks': [
      {
        'week': '2026-12-21',
        'registered': 5,
        'day': {'players': 4, 'returned': 1},
      },
    ],
    'games': [
      {'code': 'ticket', 'players': 8},
      {'code': 'from_a_newer_server', 'players': 3},
    ],
  });
}
