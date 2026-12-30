import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/features/admin/domain/content_report.dart';
import 'package:tipsterino/src/features/admin/domain/server_setting.dart';
import 'package:tipsterino/src/features/admin/domain/staff_decision.dart';
import 'package:tipsterino/src/features/admin/domain/staff_league.dart';
import 'package:tipsterino/src/features/admin/domain/staff_status.dart';
import 'package:tipsterino/src/features/admin/domain/staff_user.dart';
import 'package:tipsterino/src/features/admin/presentation/admin_labels.dart';
import 'package:tipsterino/src/features/admin/presentation/screens/admin_screen.dart';
import 'package:tipsterino/src/features/admin/presentation/state/admin_providers.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/login_screen.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/home/presentation/screens/home_screen.dart';

import '../support/fake_admin_repository.dart';

const _player = FriendProfile(id: 'u1', nickname: 'player');

/// A row of the answer of `staff_list_reports`.
ContentReport _report({String target = 'message', bool canRemove = true}) =>
    ContentReport.fromMap({
      'id': 'r1',
      'created_at': '2026-12-27T10:00:00+00:00',
      'target_type': target,
      'content': 'rude words',
      'user': {'id': 'u1', 'nickname': 'player', 'avatar_key': 'fox'},
      'entries': [
        {'reason': 'offensive', 'note': null, 'reporter': 'anna'},
        {'reason': 'other', 'note': 'again', 'reporter': null},
      ],
      'can_act': true,
      'can_remove': canRemove,
      'earlier_decisions': 2,
      'resolved_at': null,
      'resolution': null,
      'resolved_by': null,
    });

/// A row of the answer of `staff_list_decisions`.
StaffDecision _decision({String? email = 'player@example.com'}) =>
    StaffDecision.fromMap({
      'id': 'd1',
      'created_at': '2026-12-27T10:00:00+00:00',
      'user': {'id': 'u1', 'nickname': 'player', 'avatar_key': 'fox'},
      'email': email,
      'staff': 'boss',
      'actions': ['remove_content', 'suspend'],
      'reason': 'insult',
      'content': 'rude words',
      'suspended_until': null,
      'old_name': null,
      'new_name': null,
      'amount': null,
      'notified_at': null,
    });

StaffUser _user({
  bool isSuspended = false,
  bool canAct = true,
  bool isTester = false,
}) => StaffUser(
  isTester: isTester,
  profile: _player,
  createdAt: DateTime.utc(2026, 12, 1),
  email: 'player@example.com',
  balance: 500,
  points: 12,
  isSuspended: isSuspended,
  canAct: canAct,
  teamName: 'Eagles',
  isCaptain: true,
);

void main() {
  final loc = AppLocalizationsEn();
  late FakeAdminRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeAdminRepository();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    AuthStatus status = AuthStatus.authenticated,
    Size size = const Size(1000, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: AuthViewState(status: status),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: false),
          ),
          adminRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  group('who can open it', () {
    testWidgets('a guest signs in first', (tester) async {
      await open(tester, '/admin', status: AuthStatus.unauthenticated);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('a player is led to the front page', (tester) async {
      repository.status = const StaffStatus();
      for (final page in ['/admin', '/admin/users/u1']) {
        await open(tester, page);
        expect(find.byType(HomeScreen), findsOneWidget);
      }
    });

    testWidgets('a moderator has no settings', (tester) async {
      repository.status = const StaffStatus(isStaff: true);
      await open(tester, '/admin');
      expect(find.text(loc.admin_tab_reports), findsOneWidget);
      expect(find.text(loc.admin_tab_settings), findsNothing);
    });

    testWidgets('the settings lead only the staff to it', (tester) async {
      await open(tester, '/settings');
      await tap(tester, loc.admin_title);
      expect(find.byType(AdminScreen), findsOneWidget);
    });
  });

  group('reports', () {
    testWidgets('show what was reported, and by whom', (tester) async {
      repository.openReports = [_report()];
      await open(tester, '/admin');
      expect(find.text('rude words'), findsOneWidget);
      expect(
        find.text('${loc.safety_report_reason_offensive} (anna)'),
        findsOneWidget,
      );
      expect(
        find.text('${loc.safety_report_reason_other}: again'),
        findsOneWidget,
      );
      expect(find.text(loc.admin_earlier_decisions(2)), findsOneWidget);
    });

    testWidgets('one is closed without action', (tester) async {
      repository.openReports = [_report()];
      await open(tester, '/admin');
      await tap(tester, loc.admin_dismiss);
      expect(repository.calls, contains('dismiss r1'));
      expect(find.text(loc.admin_reports_none), findsOneWidget);
    });

    testWidgets('a message is deleted and its sender suspended', (
      tester,
    ) async {
      repository.openReports = [_report()];
      await open(tester, '/admin');
      await tap(tester, loc.admin_decide);
      await tap(tester, loc.admin_sanction_suspend);
      await tap(tester, loc.admin_suspend_days(30));

      // The reason goes into the email, so it cannot be left out.
      await tap(tester, loc.admin_decision_submit);
      expect(find.text(loc.admin_reason_missing), findsOneWidget);
      expect(repository.requests, isEmpty);

      await tester.enterText(field(loc.admin_reason), ' insult ');
      await tap(tester, loc.admin_decision_submit);
      final request = repository.requests.single;
      expect(request.actions, {StaffAction.removeContent, StaffAction.suspend});
      expect(request.reportId, 'r1');
      expect(request.reason, 'insult');
      expect(request.days, 30);
      expect(find.text(loc.admin_decision_done), findsOneWidget);
    });

    testWidgets('a refused decision keeps the form', (tester) async {
      repository
        ..openReports = [_report(target: 'profile', canRemove: false)]
        ..refusal = StaffRefusal.nameTaken;
      await open(tester, '/admin');
      await tap(tester, loc.admin_decide);
      await tap(tester, loc.admin_decision_submit);
      expect(find.text(loc.admin_decision_none), findsOneWidget);

      await tap(tester, loc.admin_action_rename_user);
      await tester.enterText(field(loc.admin_new_name), 'other');
      await tester.enterText(field(loc.admin_reason), 'offensive');
      await tap(tester, loc.admin_decision_submit);
      expect(repository.requests.single.name, 'other');
      expect(find.text(loc.admin_refusal_name_taken), findsOneWidget);
    });

    testWidgets('a moderator cannot suspend without an end', (tester) async {
      repository
        ..status = const StaffStatus(isStaff: true)
        ..openReports = [_report()];
      await open(tester, '/admin');
      await tap(tester, loc.admin_decide);
      await tap(tester, loc.admin_sanction_suspend);
      expect(find.text(loc.admin_suspend_days(30)), findsOneWidget);
      expect(find.text(loc.admin_suspend_forever), findsNothing);
    });
  });

  group('users', () {
    testWidgets('are searched after a pause in typing', (tester) async {
      repository.users = [
        StaffUserSummary(
          profile: _player,
          createdAt: DateTime.utc(2026, 12, 1),
          isSuspended: true,
        ),
      ];
      await open(tester, '/admin');
      await tap(tester, loc.admin_tab_users);
      await tester.enterText(find.byType(TextField), 'pl');
      await tester.enterText(find.byType(TextField), 'player ');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(repository.calls, ['search "" false', 'search "player" false']);

      repository.user = _user(isSuspended: true);
      await tap(tester, 'player');
      expect(
        find.text(loc.admin_user_email_unconfirmed('player@example.com')),
        findsOneWidget,
      );
      expect(find.text(loc.admin_lift_suspension), findsOneWidget);
    });

    testWidgets('the balance is corrected, with a reason', (tester) async {
      repository.user = _user();
      await open(tester, '/admin/users/u1');
      await tap(tester, loc.admin_adjust_balance);
      await tester.enterText(field(loc.admin_reason), 'bug');
      await tester.enterText(field(loc.admin_adjust_balance_amount), '0');
      await tap(tester, loc.admin_adjust_credit);
      expect(find.text(loc.admin_adjust_balance_invalid), findsOneWidget);

      // Taking away is a choice, because phones have no minus sign for numbers.
      await tester.enterText(field(loc.admin_adjust_balance_amount), '-50');
      await tap(tester, loc.admin_adjust_credit);
      expect(repository.requests, isEmpty);
      await tester.enterText(field(loc.admin_adjust_balance_amount), '50');
      await tester.tap(find.text(loc.admin_adjust_debit));
      await tester.pumpAndSettle();
      await tap(tester, loc.admin_adjust_debit);
      expect(repository.requests.single.amount, -50);
      expect(repository.requests.single.actions, {StaffAction.adjustBalance});
    });

    testWidgets('TippDucks are credited, with a reason', (tester) async {
      repository.user = _user();
      await open(tester, '/admin/users/u1');
      expect(
        find.text('${loc.coins(500)} · ${loc.shop_points(12)}'),
        findsOneWidget,
      );
      await tap(tester, loc.admin_adjust_points);
      await tester.enterText(field(loc.admin_reason), 'gift');
      await tester.enterText(field(loc.admin_adjust_points_amount), '1001');
      await tap(tester, loc.admin_adjust_credit);
      expect(find.text(loc.admin_adjust_points_invalid(1000)), findsOneWidget);

      await tester.enterText(field(loc.admin_adjust_points_amount), '20');
      await tap(tester, loc.admin_adjust_credit);
      final request = repository.requests.single;
      expect(request.actions, {StaffAction.adjustPoints});
      expect(request.amount, 20);
      expect(request.reason, 'gift');
    });

    testWidgets('an account is deleted only after typing its name', (
      tester,
    ) async {
      repository.user = _user();
      await open(tester, '/admin/users/u1');
      await tap(tester, loc.admin_delete_user);
      await tap(tester, loc.admin_delete_user_submit);
      expect(repository.calls, isEmpty);
      await tester.enterText(field(loc.admin_nickname), 'player');
      await tap(tester, loc.admin_delete_user_submit);
      expect(repository.calls, contains('delete u1 player'));
      expect(find.byType(AdminScreen), findsOneWidget);
    });

    testWidgets('a protected one has no buttons', (tester) async {
      repository.user = _user(canAct: false);
      await open(tester, '/admin/users/u1');
      expect(find.text(loc.admin_refusal_protected), findsOneWidget);
      expect(find.text(loc.admin_delete_user), findsNothing);
    });

    testWidgets('one is made a moderator', (tester) async {
      repository.user = _user();
      await open(tester, '/admin/users/u1');
      await tap(tester, loc.admin_make_moderator);
      await tap(tester, loc.admin_setting_save);
      expect(repository.calls, ['moderator u1 true']);
    });
  });

  group('decisions', () {
    testWidgets('wait until the email is sent', (tester) async {
      repository.decisions = [_decision()];
      await open(tester, '/admin');
      await tap(tester, loc.admin_tab_decisions);
      expect(find.text(loc.admin_done_suspend), findsOneWidget);
      await tap(tester, loc.admin_email_mark_sent);
      expect(repository.calls, contains('notified d1'));
    });

    testWidgets('a moderator sees that the email waits', (tester) async {
      repository
        ..status = const StaffStatus(isStaff: true)
        ..decisions = [_decision(email: null)];
      await open(tester, '/admin');
      await tap(tester, loc.admin_tab_decisions);
      expect(find.text(loc.admin_email_waiting), findsOneWidget);
      expect(find.text(loc.admin_email_write), findsNothing);
    });

    test('the email has the decision, the reason and the way to object', () {
      final email = loc.decisionEmail(_decision());
      for (final part in [
        loc.admin_done_remove_content,
        loc.admin_done_suspend,
        'insult',
        'rude words',
        loc.admin_email_appeal,
      ]) {
        expect(email, contains(part));
      }
      expect(email, isNot(contains('boss')));
    });
  });

  testWidgets('an admin makes a tester', (tester) async {
    repository.user = _user();
    await open(tester, '/admin/users/u1');
    await tap(tester, loc.admin_make_tester);
    await tap(tester, loc.admin_setting_save);
    expect(repository.calls, ['tester u1 true']);
  });

  testWidgets('an admin removes a tester', (tester) async {
    repository.user = _user(isTester: true);
    await open(tester, '/admin/users/u1');
    await tap(tester, loc.admin_remove_tester);
    await tap(tester, loc.admin_setting_save);
    expect(repository.calls, ['tester u1 false']);
  });

  group('settings', () {
    setUp(() {
      repository.settings = const [
        ServerSetting(
          key: 'feed_enabled',
          value: 0,
          min: 0,
          max: 1,
          description: 'Feed',
        ),
        ServerSetting(
          key: 'stake_max',
          value: 500,
          min: 1,
          max: 1000,
          description: 'Stake',
        ),
      ];
    });

    testWidgets('a switch asks before it changes', (tester) async {
      await open(tester, '/admin');
      await tap(tester, loc.admin_tab_settings);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text(loc.admin_setting_feed_info), findsOneWidget);
      expect(repository.calls, isEmpty);
      await tap(tester, loc.admin_setting_turn_on);
      expect(repository.calls, ['set feed_enabled 1']);
    });

    testWidgets('a new feature can be on for the testers only', (tester) async {
      repository.settings = [
        ServerSetting.fromMap(const {
          'key': 'badges_enabled',
          'value': 0,
          'min': 0,
          'max': 2,
          'description': 'Badges',
          'tester_mode': true,
        }),
      ];
      await open(tester, '/admin');
      await tap(tester, loc.admin_tab_settings);
      expect(find.text(loc.admin_setting_off), findsOneWidget);
      await tap(tester, 'Badges');
      await tap(tester, loc.admin_setting_testers);
      expect(find.text(loc.admin_tester_info), findsOneWidget);
      await tap(tester, loc.admin_setting_save);
      expect(repository.calls, ['set badges_enabled 2']);
    });

    testWidgets('a number stays in its range', (tester) async {
      await open(tester, '/admin');
      await tap(tester, loc.admin_tab_settings);
      await tap(tester, 'Stake');
      await tester.enterText(field('stake_max'), '1001');
      await tap(tester, loc.admin_setting_save);
      expect(find.text(loc.admin_refusal_out_of_range), findsOneWidget);
      await tester.enterText(field('stake_max'), '400');
      await tap(tester, loc.admin_setting_save);
      expect(repository.calls, ['set stake_max 400']);
    });
  });

  testWidgets('an admin makes a league a reserve one', (tester) async {
    repository.leagues = const [
      StaffLeague(
        id: 39,
        name: 'Premier League',
        countryCode: 'GB-ENG',
        state: LeagueState.on,
        matches: 10,
        withOdds: 8,
      ),
      StaffLeague(
        id: 113,
        name: 'Allsvenskan',
        countryCode: 'SE',
        state: LeagueState.off,
        matches: 0,
        withOdds: 0,
      ),
    ];
    await open(tester, '/admin');
    await tester.tap(find.text(loc.admin_tab_leagues));
    await tester.pumpAndSettle();
    expect(find.text('England · ${loc.admin_league_odds(10, 8)}'), findsOne);

    await tester.tap(find.text('Allsvenskan'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);
    await tester.tap(find.text(loc.admin_league_reserve));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.admin_setting_save));
    await tester.pumpAndSettle();
    expect(repository.calls, ['league 113 reserve']);
  });

  testWidgets('everything fits a small phone', (tester) async {
    repository
      ..status = const StaffStatus(
        isStaff: true,
        isAdmin: true,
        openReports: 12,
        unsentEmails: 3,
      )
      ..openReports = [_report()]
      ..decisions = [_decision()]
      ..user = _user(isSuspended: true);
    // Overflowing content fails the test by itself.
    await open(tester, '/admin', size: const Size(320, 568));
    await tap(tester, loc.admin_decide);
    await tap(tester, loc.common_cancel);
    await open(tester, '/admin/users/u1', size: const Size(320, 568));
    expect(find.text('player'), findsWidgets);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(loc.admin_adjust_points));
    await tester.pumpAndSettle();
    await tap(tester, loc.admin_adjust_points);
    final info = tester.renderObject<RenderParagraph>(
      find.text(loc.admin_adjust_points_reason_info),
    );
    expect(info.didExceedMaxLines, isFalse);
  });

  testWidgets('an admin sees how many players come back', (tester) async {
    await open(tester, '/admin');
    await tester.ensureVisible(find.text(loc.admin_tab_visits));
    await tester.tap(find.text(loc.admin_tab_visits));
    await tester.pumpAndSettle();
    expect(find.text(loc.admin_visits_active(9)), findsOneWidget);
    expect(find.text(loc.admin_visits_game('ticket')), findsOneWidget);
    expect(find.text(loc.admin_visits_game('x')), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    // Too early to tell.
    expect(find.text('–'), findsNWidgets(2));
  });
}
