import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/content_report.dart';
import '../domain/server_setting.dart';
import '../domain/staff_decision.dart';
import '../domain/staff_league.dart';
import '../domain/staff_status.dart';
import '../domain/staff_user.dart';
import '../domain/visit_stats.dart';

/// The admin page. The server checks the role of the caller in every call.
/// Changes answer null when done, or why they were refused.
abstract class AdminRepository {
  Future<StaffStatus> fetchStatus();

  /// Open reports, oldest first, or the latest closed ones.
  Future<List<ContentReport>> fetchReports({required bool isOpen});

  Future<StaffRefusal?> dismissReport(String reportId);

  Future<StaffRefusal?> decide(DecisionRequest request);

  /// Latest first, of one user if given.
  Future<List<StaffDecision>> fetchDecisions({
    String? userId,
    bool isOnlyUnsent = false,
  });

  /// The email about the decision was sent.
  Future<void> markNotified(String decisionId);

  /// Newest first, at most [userListLimit].
  Future<List<StaffUserSummary>> fetchUsers({
    String query = '',
    bool isOnlySuspended = false,
  });

  static const userListLimit = 50;

  /// Null when there is no such user.
  Future<StaffUser?> fetchUser(String userId);

  Future<void> setModerator(String userId, {required bool isModerator});

  /// Testers see the features that are switched on only for them.
  Future<void> setTester(String userId, {required bool isTester});

  /// Needs the [nickname] of the user again, because it cannot be undone.
  Future<StaffRefusal?> deleteUser(String userId, {required String nickname});

  Future<List<ServerSetting>> fetchSettings();

  Future<StaffRefusal?> changeSetting(String key, int value);

  Future<List<SettingChange>> fetchSettingChanges();

  Future<List<StaffLeague>> fetchLeagues();

  Future<void> setLeague(int leagueId, {required bool isEnabled});

  Future<VisitStats> fetchVisitStats();
}

class SupabaseAdminRepository implements AdminRepository {
  const SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  Future<List<T>> _list<T>(
    String function,
    T Function(Map<String, dynamic>) fromMap, [
    Map<String, dynamic>? params,
  ]) async {
    final rows = await _client.rpc<List<dynamic>>(function, params: params);
    return rows.cast<Map<String, dynamic>>().map(fromMap).toList();
  }

  Future<StaffRefusal?> _change(
    String function,
    Map<String, dynamic> params,
  ) async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      function,
      params: params,
    );
    if (answer['done'] == true) return null;
    return StaffRefusal.values.firstWhere(
      (refusal) => refusal.value == answer['reason'],
      orElse: () => throw StateError('Unknown refusal: ${answer['reason']}'),
    );
  }

  @override
  Future<StaffStatus> fetchStatus() async => StaffStatus.fromMap(
    await _client.rpc<Map<String, dynamic>>('staff_status'),
  );

  @override
  Future<List<ContentReport>> fetchReports({required bool isOpen}) =>
      _list('staff_list_reports', ContentReport.fromMap, {'p_open': isOpen});

  @override
  Future<StaffRefusal?> dismissReport(String reportId) =>
      _change('staff_dismiss_report', {'p_report_id': reportId});

  @override
  Future<StaffRefusal?> decide(DecisionRequest request) =>
      _change('staff_decide', {
        'p_user_id': request.userId,
        'p_actions': [for (final action in request.actions) action.value],
        'p_reason': request.reason,
        'p_report_id': request.reportId,
        'p_days': request.days,
        'p_name': request.name,
        'p_amount': request.amount,
      });

  @override
  Future<List<StaffDecision>> fetchDecisions({
    String? userId,
    bool isOnlyUnsent = false,
  }) => _list('staff_list_decisions', StaffDecision.fromMap, {
    'p_user_id': userId,
    'p_only_unsent': isOnlyUnsent,
  });

  @override
  Future<void> markNotified(String decisionId) => _client.rpc<void>(
    'staff_mark_notified',
    params: {'p_decision_id': decisionId},
  );

  @override
  Future<List<StaffUserSummary>> fetchUsers({
    String query = '',
    bool isOnlySuspended = false,
  }) => _list('staff_list_users', StaffUserSummary.fromMap, {
    'p_query': query,
    'p_only_suspended': isOnlySuspended,
  });

  @override
  Future<StaffUser?> fetchUser(String userId) async {
    final user = await _client.rpc<Map<String, dynamic>?>(
      'staff_get_user',
      params: {'p_user_id': userId},
    );
    return user == null ? null : StaffUser.fromMap(user);
  }

  @override
  Future<void> setModerator(String userId, {required bool isModerator}) =>
      _client.rpc<void>(
        'staff_set_moderator',
        params: {'p_user_id': userId, 'p_is_moderator': isModerator},
      );

  @override
  Future<void> setTester(String userId, {required bool isTester}) =>
      _client.rpc<void>(
        'staff_set_tester',
        params: {'p_user_id': userId, 'p_is_tester': isTester},
      );

  @override
  Future<StaffRefusal?> deleteUser(String userId, {required String nickname}) =>
      _change('staff_delete_user', {
        'p_user_id': userId,
        'p_nickname': nickname,
      });

  @override
  Future<List<ServerSetting>> fetchSettings() =>
      _list('staff_list_settings', ServerSetting.fromMap);

  @override
  Future<StaffRefusal?> changeSetting(String key, int value) =>
      _change('staff_change_setting', {'p_key': key, 'p_value': value});

  @override
  Future<List<SettingChange>> fetchSettingChanges() =>
      _list('staff_list_setting_changes', SettingChange.fromMap);

  @override
  Future<List<StaffLeague>> fetchLeagues() =>
      _list('staff_list_leagues', StaffLeague.fromMap);

  @override
  Future<void> setLeague(int leagueId, {required bool isEnabled}) =>
      _client.rpc<void>(
        'staff_set_league',
        params: {'p_league_id': leagueId, 'p_is_enabled': isEnabled},
      );

  @override
  Future<VisitStats> fetchVisitStats() async => VisitStats.fromMap(
    await _client.rpc<Map<String, dynamic>>('staff_visit_stats'),
  );
}
