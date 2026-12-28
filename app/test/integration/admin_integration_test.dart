// The admin page against a running Supabase stack: a report, a suspension that
// the sign-in service enforces, and settings.
// Run by .github/workflows/ci_db.yml; locally:
//   ./scripts/flutter.sh test test/integration/admin_integration_test.dart
// Needs psql, because only the server can add an admin.
@Tags(['live-supabase'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:tipsterino/src/features/admin/data/admin_repository.dart';
import 'package:tipsterino/src/features/admin/domain/staff_decision.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';

import '../support/live_database.dart';
import '../support/live_supabase.dart';

Future<void> _makeAdmin(String userId) => runSql(
  "insert into public.staff (user_id, role) values ('$userId', 'admin')",
);

void main() {
  test('an admin decides about a report, and the server enforces it', () async {
    final runId = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final admin = await LiveUser.register('adm_a_$runId');
    addTearDown(admin.client.dispose);
    final player = await LiveUser.register('adm_p_$runId');
    addTearDown(player.client.dispose);

    final repository = SupabaseAdminRepository(admin.client);
    expect((await repository.fetchStatus()).isStaff, isFalse);
    await expectLater(
      repository.fetchUsers(),
      throwsA(isA<PostgrestException>()),
    );
    await _makeAdmin(admin.id);
    expect((await repository.fetchStatus()).isAdmin, isTrue);

    await SupabaseSafetyRepository(admin.client).report(
      target: ReportTarget.profile,
      targetId: player.id,
      reason: ReportReason.offensive,
    );
    final report = (await repository.fetchReports(
      isOpen: true,
    )).singleWhere((report) => report.user.id == player.id);
    expect(report.entries.single.reporter, 'adm_a_$runId');

    expect(
      await repository.decide(
        DecisionRequest(
          userId: player.id,
          actions: const {StaffAction.renameUser, StaffAction.suspend},
          reason: 'offensive name',
          reportId: report.id,
          days: 7,
          name: 'adm_n_$runId',
        ),
      ),
      isNull,
    );
    final decision = (await repository.fetchDecisions(
      userId: player.id,
    )).single;
    expect(decision.newName, 'adm_n_$runId');
    expect(decision.email, 'adm_p_$runId@example.com');
    await repository.markNotified(decision.id);

    // Neither the running session nor a new one goes on.
    final isBanned = throwsA(
      isA<AuthException>().having((e) => e.code, 'code', 'user_banned'),
    );
    Future<void> signIn() => player.client.auth.signInWithPassword(
      email: 'adm_p_$runId@example.com',
      password: 'ValidP@ss1',
    );
    await expectLater(player.client.auth.refreshSession(), isBanned);
    await expectLater(signIn(), isBanned);

    final suspended = (await repository.fetchUser(player.id))!;
    expect(suspended.isSuspended, isTrue);
    expect(suspended.suspendedUntil, isNotNull);

    // Without an end, the sign-in service has to understand the date too.
    for (final (action, whenSignedIn) in [
      (StaffAction.suspend, isBanned),
      (StaffAction.liftSuspension, completes),
    ]) {
      await repository.decide(
        DecisionRequest(userId: player.id, actions: {action}, reason: 'test'),
      );
      await expectLater(signIn(), whenSignedIn);
    }

    final settings = await repository.fetchSettings();
    final stake = settings.singleWhere((setting) => setting.key == 'stake_max');
    expect(
      await repository.changeSetting('stake_max', stake.max + 1),
      StaffRefusal.outOfRange,
    );
    expect(await repository.changeSetting('stake_max', stake.value), isNull);
    await repository.fetchSettingChanges();

    final league = (await repository.fetchLeagues()).first;
    await repository.setLeague(league.id, isEnabled: league.isEnabled);

    expect(
      await repository.deleteUser(player.id, nickname: 'adm_n_$runId'),
      isNull,
    );
    expect(await repository.fetchUser(player.id), isNull);
  });
}
