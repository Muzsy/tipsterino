import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/auth/auth.dart';

import '../../data/admin_repository.dart';
import '../../domain/content_report.dart';
import '../../domain/server_setting.dart';
import '../../domain/staff_decision.dart';
import '../../domain/staff_league.dart';
import '../../domain/staff_status.dart';
import '../../domain/staff_user.dart';
import '../../domain/visit_stats.dart';

/// Null when Supabase is not configured or nobody is signed in.
final adminRepositoryProvider = Provider<AdminRepository?>((ref) {
  final client = ref.watch(supabaseConfigProvider).client;
  final userId = ref.watch(currentUserIdProvider);
  if (client == null || userId == null) return null;
  return SupabaseAdminRepository(client);
});

final staffStatusProvider = FutureProvider.autoDispose<StaffStatus>(
  (ref) async =>
      await ref.watch(adminRepositoryProvider)?.fetchStatus() ??
      const StaffStatus(),
);

/// Open or closed reports.
final reportsProvider = FutureProvider.autoDispose
    .family<List<ContentReport>, bool>(
      (ref, isOpen) =>
          ref.watch(adminRepositoryProvider)!.fetchReports(isOpen: isOpen),
    );

typedef DecisionFilter = ({String? userId, bool isOnlyUnsent});

final decisionsProvider = FutureProvider.autoDispose
    .family<List<StaffDecision>, DecisionFilter>(
      (ref, filter) => ref
          .watch(adminRepositoryProvider)!
          .fetchDecisions(
            userId: filter.userId,
            isOnlyUnsent: filter.isOnlyUnsent,
          ),
    );

typedef UserFilter = ({String query, bool isOnlySuspended});

final staffUsersProvider = FutureProvider.autoDispose
    .family<List<StaffUserSummary>, UserFilter>(
      (ref, filter) => ref
          .watch(adminRepositoryProvider)!
          .fetchUsers(
            query: filter.query,
            isOnlySuspended: filter.isOnlySuspended,
          ),
    );

final staffUserProvider = FutureProvider.autoDispose.family<StaffUser?, String>(
  (ref, userId) => ref.watch(adminRepositoryProvider)!.fetchUser(userId),
);

final serverSettingsProvider = FutureProvider.autoDispose<List<ServerSetting>>(
  (ref) => ref.watch(adminRepositoryProvider)!.fetchSettings(),
);

final settingChangesProvider = FutureProvider.autoDispose<List<SettingChange>>(
  (ref) => ref.watch(adminRepositoryProvider)!.fetchSettingChanges(),
);

final staffLeaguesProvider = FutureProvider.autoDispose<List<StaffLeague>>(
  (ref) => ref.watch(adminRepositoryProvider)!.fetchLeagues(),
);

final visitStatsProvider = FutureProvider.autoDispose<VisitStats>(
  (ref) => ref.watch(adminRepositoryProvider)!.fetchVisitStats(),
);

/// After a decision: it shows on every list.
void refreshStaffLists(WidgetRef ref) {
  ref.invalidate(staffStatusProvider);
  ref.invalidate(reportsProvider);
  ref.invalidate(decisionsProvider);
  ref.invalidate(staffUsersProvider);
  ref.invalidate(staffUserProvider);
}
