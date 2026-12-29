import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/home/data/home_highlights_repository.dart';
import 'package:tipsterino/src/features/home/domain/home_highlight.dart';
import 'package:tipsterino/src/features/home/presentation/state/home_highlights_providers.dart';
import 'package:tipsterino/src/features/home/presentation/widgets/highlight_tile.dart';
import 'package:tipsterino/src/features/home/presentation/widgets/profile_header.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/features/wallet/application/wallet_providers.dart';
import 'package:tipsterino/src/features/wallet/wallet.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';

import '../support/app_fonts.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_tasks_repository.dart';
import '../support/fake_wallet_repository.dart';

class _FakeHighlights implements HomeHighlightsRepository {
  List<Map<String, dynamic>> rows = [];
  bool fails = false;

  @override
  Future<List<HomeHighlight>> fetch() async {
    if (fails) throw Exception('offline');
    return HomeHighlight.listFrom(rows);
  }
}

void main() {
  final loc = AppLocalizationsEn();
  late _FakeHighlights highlights;
  late FakeWalletRepository wallet;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    highlights = _FakeHighlights();
    wallet = FakeWalletRepository(balance: 1240);
  });

  Future<void> pump(
    WidgetTester tester, {
    bool isEnabled = true,
    AuthStatus status = AuthStatus.authenticated,
    Size size = const Size(390, 3000),
    DisplaySettings settings = const DisplaySettings(locale: Locale('en')),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDisplaySettingsProvider.overrideWithValue(settings),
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
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({
              'home_highlights_enabled': isEnabled ? 1 : 0,
              'machine_enabled': 1,
              'teams_enabled': 1,
            }),
          ),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(testProfile(avatarKey: 'fox')),
          ),
          walletRepositoryProvider.overrideWithValue(wallet),
          tasksRepositoryProvider.overrideWithValue(
            FakeTasksRepository(
              const TaskBoard(
                xp: 2400,
                level: 7,
                levelXp: 2100,
                nextLevelXp: 2800,
                tasks: [],
              ),
            ),
          ),
          homeHighlightsRepositoryProvider.overrideWithValue(highlights),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String location(WidgetTester tester) => GoRouter.of(
    tester.element(find.byType(Scaffold).last),
  ).state.uri.toString();

  testWidgets('shows the user and the first three known facts', (tester) async {
    highlights.rows = [
      {'kind': 'from_a_newer_server', 'value': 1},
      {'kind': 'open_tips', 'value': 1, 'code': 'team'},
      {'kind': 'hit_streak', 'value': 3},
      {'kind': 'best_odds', 'value': 3.4},
      {'kind': 'do_tip'},
    ];
    await pump(tester);

    expect(find.byType(BalanceCard), findsNothing);
    expect(find.text('nick_me'), findsOneWidget);
    expect(find.text(loc.tasks_level(7)), findsOneWidget);
    expect(find.text('1,240'), findsOneWidget);
    expect(find.byType(HighlightTile), findsNWidgets(3));
    expect(find.text('open tip'), findsOneWidget);
    expect(find.text(loc.highlight_hit_streak), findsOneWidget);
    expect(find.text('3.40'), findsOneWidget);

    await tester.tap(find.text('3.40'));
    await tester.pumpAndSettle();
    expect(location(tester), '/profile');
  });

  testWidgets('without the facts the rest of the card stays', (tester) async {
    highlights.fails = true;
    await pump(tester);
    expect(find.byType(HighlightTile), findsNothing);
    expect(find.text('1,240'), findsOneWidget);
  });

  testWidgets('a failed balance can be loaded again', (tester) async {
    wallet.fails = true;
    await pump(tester);
    wallet.fails = false;
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('1,240'), findsOneWidget);
  });

  testWidgets('switched off, or for a guest, the home screen is as before', (
    tester,
  ) async {
    await pump(tester, isEnabled: false);
    expect(find.byType(ProfileHeader), findsNothing);
    expect(find.byType(BalanceCard), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, status: AuthStatus.unauthenticated);
    expect(find.byType(ProfileHeader), findsNothing);
  });

  testWidgets('every kind opens a page', (tester) async {
    for (final kind in HighlightKind.values) {
      highlights.rows = [
        {'kind': kind.value, 'value': 2, 'other': 1, 'id': 'x'},
      ];
      await tester.pumpWidget(const SizedBox());
      await pump(tester);
      await tester.tap(find.byType(HighlightTile));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileHeader), findsNothing, reason: kind.value);
      expect(tester.takeException(), isNull, reason: kind.value);
    }
  });

  testWidgets('long words fit in every look on a small phone', (tester) async {
    await loadAppFonts(tester);
    final hu = AppLocalizationsHu();
    highlights.rows = [
      {'kind': 'question_streak', 'value': 12},
      {'kind': 'best_odds', 'value': 12.5},
      {'kind': 'do_challenge'},
    ];
    for (final look in AppLook.values) {
      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        size: const Size(320, 2000),
        settings: DisplaySettings(locale: const Locale('hu'), look: look),
      );
      expect(find.text(hu.highlight_question_streak), findsOneWidget);
      expect(tester.takeException(), isNull, reason: look.name);
    }
  });
}
