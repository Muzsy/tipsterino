import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/auth/presentation/screens/login_screen.dart';
import 'package:tipsterino/src/features/leaderboard/domain/leaderboard.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/state/leaderboard_providers.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/weekly_leaderboard_block.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/leaderboard_row.dart';
import 'package:tipsterino/src/features/leaderboard/presentation/widgets/podium.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/fake_leaderboard_repository.dart';

/// An answer of `get_leaderboard`.
Map<String, dynamic> _row(String id, int? rank, {int net = 0, int won = 2}) => {
  'rank': rank,
  'user_id': id,
  'nickname': 'nick_$id',
  'avatar_key': 'fox',
  'net': net,
  'won': won,
  'lost': 1,
};

Leaderboard _leaderboard({
  List<Map<String, dynamic>> entries = const [],
  Map<String, dynamic>? me,
}) => Leaderboard.fromMap({
  'period': 'week',
  'scope': 'everyone',
  'starts_at': '2026-12-20T23:00:00+00:00',
  'ends_at': '2026-12-27T23:00:00+00:00',
  'updated_at': '2026-12-26T12:00:00+00:00',
  'min_tickets': 5,
  'entries': entries,
  'me': me,
});

void main() {
  final loc = AppLocalizationsEn();
  late FakeLeaderboardRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeLeaderboardRepository(_leaderboard());
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    AuthStatus status = AuthStatus.authenticated,
  }) async {
    tester.view.physicalSize = const Size(1200, 4500);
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
          leaderboardRepositoryProvider.overrideWithValue(repository),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('shows places, results and what the user still needs', (
    tester,
  ) async {
    repository.leaderboard = _leaderboard(
      entries: [_row('a', 1, net: 1240), _row('b', 2, net: -30)],
      me: _row('me', null, net: 10),
    );
    await open(tester, '/leaderboard');

    expect(find.text('+1,240'), findsOneWidget);
    expect(find.text('-30'), findsOneWidget);
    // The podium has them in two lines, the own row in one.
    expect(find.text('67% hits'), findsNWidgets(2));
    expect(find.text('3 tickets · 67% hits'), findsOneWidget);
    expect(find.text(loc.leaderboard_me('nick_me')), findsOneWidget);
    expect(find.text(loc.leaderboard_missing(2)), findsOneWidget);
  });

  testWidgets('the own row is not repeated below a list that has it', (
    tester,
  ) async {
    repository.leaderboard = _leaderboard(
      entries: [_row('a', 1), _row('me', 2)],
      me: _row('me', 2),
    );
    await open(tester, '/leaderboard');
    expect(find.byType(LeaderboardRow), findsNothing);
    expect(find.text(loc.leaderboard_me('nick_me')), findsOneWidget);
  });

  testWidgets('the first three stand on a podium, in every look', (
    tester,
  ) async {
    repository.leaderboard = _leaderboard(
      entries: [
        _row('a', 1, net: 1240),
        _row('b', 2),
        _row('c', 2),
        _row('me', 4),
      ],
      me: _row('me', 4),
    );
    await open(tester, '/leaderboard');
    // A small phone.
    tester.view.physicalSize = const Size(960, 3000);
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(Podium)),
    ).read(displaySettingsProvider.notifier);
    for (final look in AppLook.values) {
      await settings.setLook(look);
      await tester.pumpAndSettle();
      expect(find.byType(LeaderboardRow), findsOneWidget);
      final [winner, second, third] = [
        for (final id in ['a', 'b', 'c'])
          tester.getCenter(find.text('nick_$id')),
      ];
      expect(second.dx < winner.dx && winner.dx < third.dx, isTrue);
      expect(winner.dy, lessThan(second.dy));
      // They share the place.
      expect(third.dy, second.dy);
    }
    await tester.tap(find.text('nick_b'));
    await tester.pumpAndSettle();
    expect(
      GoRouter.of(tester.element(find.byType(Scaffold).last)).state.uri.path,
      contains('b'),
    );
  });

  testWidgets('period and friends are asked from the server', (tester) async {
    await open(tester, '/leaderboard');
    expect(find.text(loc.leaderboard_empty), findsOneWidget);
    await tester.tap(find.text(loc.leaderboard_month));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.leaderboard_friends));
    await tester.pumpAndSettle();
    expect(repository.queries.last, (
      period: LeaderboardPeriod.month,
      scope: LeaderboardScope.friends,
    ));
    expect(find.text(loc.leaderboard_no_friends), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in, on the home screen too', (
    tester,
  ) async {
    repository.leaderboard = _leaderboard(entries: [_row('a', 1)]);
    await open(tester, '/leaderboard', status: AuthStatus.unauthenticated);
    expect(find.text(loc.leaderboard_guest_notice), findsOneWidget);
    expect(find.text('nick_a'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, '/home', status: AuthStatus.unauthenticated);
    expect(find.text('nick_a'), findsNothing);
    expect(find.byType(WeeklyLeaderboardBlock), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, '/leaderboard', status: AuthStatus.unauthenticated);
    await tester.tap(find.text(loc.logInButton));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('a failed load can be repeated', (tester) async {
    repository.fails = true;
    await open(tester, '/leaderboard');
    expect(find.text(loc.leaderboard_load_error), findsOneWidget);
    repository
      ..fails = false
      ..leaderboard = _leaderboard(entries: [_row('a', 1)]);
    await tester.tap(find.text(loc.common_retry));
    await tester.pumpAndSettle();
    expect(find.text('nick_a'), findsOneWidget);
  });

  testWidgets('home shows the first 3 of the week and the own row', (
    tester,
  ) async {
    repository.leaderboard = _leaderboard(
      entries: [for (var i = 1; i <= 5; i++) _row('$i', i), _row('me', 6)],
      me: _row('me', 6),
    );
    await open(tester, '/home');
    expect(find.text(loc.home_leaderboard), findsOneWidget);
    expect(find.byType(LeaderboardRow), findsNWidgets(3 + 1));
    expect(find.text('nick_4'), findsNothing);
    expect(find.text(loc.leaderboard_me('nick_me')), findsOneWidget);
  });

  testWidgets('home leaves out a week without places', (tester) async {
    await open(tester, '/home');
    expect(find.text(loc.home_leaderboard), findsNothing);
  });
}
