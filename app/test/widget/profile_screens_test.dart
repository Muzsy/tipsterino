import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/browser/install_browser.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/domain/user_profile.dart';
import 'package:tipsterino/src/features/profile/presentation/state/profile_providers.dart';
import 'package:tipsterino/src/features/settings/presentation/widgets/install_tile.dart';
import 'package:tipsterino/src/features/safety/presentation/safety_providers.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/shared/widgets/not_configured_notice.dart';

import '../support/fake_profile_repository.dart';
import '../support/fake_safety_repository.dart';
import '../support/fake_tasks_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  const stats = TicketStats(
    settled: 1204,
    won: 2,
    lost: 1,
    net: -1500,
    biggestWin: 300,
    streak: 7,
  );
  late FakeProfileRepository repository;
  late _FakeInstallBrowser installBrowser;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeProfileRepository(testProfile());
    installBrowser = _FakeInstallBrowser();
  });

  Future<void> open(
    WidgetTester tester,
    String location, {
    bool inMobileBrowser = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(
            (ref) => AuthNotifier(
              ref,
              initialState: const AuthViewState(
                status: AuthStatus.authenticated,
              ),
              autoListen: false,
            ),
          ),
          supabaseConfigProvider.overrideWithValue(
            const SupabaseConfiguration(isConfigured: true),
          ),
          profileRepositoryProvider.overrideWithValue(repository),
          isInMobileBrowserProvider.overrideWithValue(inMobileBrowser),
          installBrowserProvider.overrideWithValue(installBrowser),
          safetyRepositoryProvider.overrideWithValue(FakeSafetyRepository()),
          tasksRepositoryProvider.overrideWithValue(
            FakeTasksRepository(
              const TaskBoard(
                xp: 1350,
                level: 3,
                levelXp: 1000,
                nextLevelXp: 1500,
                tasks: [],
              ),
            ),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  testWidgets('own profile: statistics and a new avatar', (tester) async {
    repository.profile = testProfile(stats: stats);
    await open(tester, '/profile');
    expect(find.text('nick_me'), findsOneWidget);
    expect(find.text('1,204'), findsOneWidget);
    // The number is on its drawing, and is read once with what it tells.
    for (final (value, label) in [
      ('67%', loc.profile_stat_hit_rate),
      ('7', loc.profile_stat_streak),
      ('-1,500', loc.profile_stat_net),
      ('300', loc.profile_stat_biggest_win),
    ]) {
      expect(find.bySemanticsLabel('$value\n$label'), findsOneWidget);
    }

    await tester.tap(find.text(loc.room_title));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('avatar_owl')));
    await tester.pumpAndSettle();
    expect(repository.avatars, ['owl']);
  });

  testWidgets(
    'leaving before a new avatar is saved does not keep the old one',
    (tester) async {
      String? shownAvatar() => tester
          .widget<ProfileAvatar>(find.byType(ProfileAvatar))
          .profile
          .avatarKey;

      await open(tester, '/profile');
      final gate = repository.avatarGate = Completer<void>();
      await tester.tap(find.text(loc.room_title));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('avatar_owl')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.homeTab));
      await tester.pumpAndSettle();
      expect(shownAvatar(), 'neutral');

      gate.complete();
      await tester.pumpAndSettle();
      expect(shownAvatar(), 'owl');
    },
  );

  testWidgets('the level is on the own and on another profile', (tester) async {
    repository.profile = testProfile(level: 3);
    await open(tester, '/profile');
    expect(find.text(loc.tasks_level(3)), findsOneWidget);
    expect(find.text('150 XP to level 4'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    repository.profile = testProfile(
      id: 'other',
      relation: ProfileRelation.none,
      level: 4,
    );
    await open(tester, '/users/other');
    expect(find.text(loc.tasks_level(4)), findsOneWidget);
    // Only the own XP is known.
    expect(find.textContaining('XP to level'), findsNothing);
  });

  testWidgets('a click on the side menu closes a sheet in a wide window', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester, '/settings');
    for (final outside in const [Offset(100, 700), Offset(1390, 100)]) {
      await tester.tap(find.text(loc.settings_look));
      await tester.pumpAndSettle();
      expect(find.text(loc.look_stands), findsOneWidget);
      await tester.tapAt(outside);
      await tester.pumpAndSettle();
      expect(find.text(loc.look_stands), findsNothing);
    }
  });

  testWidgets('own profile without a settled ticket', (tester) async {
    await open(tester, '/profile');
    expect(find.text(loc.profile_stats_empty), findsOneWidget);
    expect(find.text(loc.profile_stat_net), findsNothing);
  });

  testWidgets('a private profile hides the statistics', (tester) async {
    repository.profile = testProfile(
      id: 'other',
      relation: ProfileRelation.none,
      isPrivate: true,
      stats: null,
    );
    await open(tester, '/users/other');
    expect(find.text(loc.profile_stats_private), findsOneWidget);
    expect(find.text(loc.friends_send_request), findsOneWidget);
  });

  testWidgets('the button follows the relation', (tester) async {
    for (final (relation, label) in [
      (ProfileRelation.friend, loc.friends_open_chat),
      (ProfileRelation.requestReceived, loc.friends_accept),
      (ProfileRelation.requestSent, loc.friends_status_request_sent),
    ]) {
      repository.profile = testProfile(id: 'other', relation: relation);
      await open(tester, '/users/other');
      expect(find.text(label), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a blocked user becomes unavailable', (tester) async {
    repository.profile = testProfile(
      id: 'other',
      relation: ProfileRelation.none,
    );
    await open(tester, '/users/other');
    await tester.tap(find.byTooltip(loc.safety_menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.safety_block));
    await tester.pumpAndSettle();
    repository.profile = null;
    await tester.tap(find.text(loc.safety_block));
    await tester.pumpAndSettle();
    expect(find.text(loc.profile_unavailable), findsOneWidget);
    expect(find.byTooltip(loc.safety_menu), findsNothing);
  });

  testWidgets('the private switch is saved, a failure is told', (tester) async {
    await open(tester, '/settings');
    bool isOn() =>
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(isOn(), isTrue);

    repository.fails = true;
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_save_error), findsOneWidget);
    expect(isOn(), isTrue);
  });

  testWidgets(
    'the settings tell how to get to the home screen of the phone',
    (tester) async {
      await open(tester, '/home', inMobileBrowser: true);
      expect(find.text(loc.settings_install), findsNothing);

      await open(tester, '/settings', inMobileBrowser: true);
      await tester.tap(find.text(loc.settings_install));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          defaultTargetPlatform == TargetPlatform.iOS
              ? loc.settings_install_ios_add
              : loc.settings_install_android_add,
        ),
        findsOneWidget,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('one tap opens the window of the browser, if it has one', (
    tester,
  ) async {
    installBrowser.offers = [true];
    await open(tester, '/settings', inMobileBrowser: true);
    await tester.tap(find.text(loc.settings_install));
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_install_done), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('refusing the window of the browser leaves the steps', (
    tester,
  ) async {
    installBrowser.offers = [false];
    await open(tester, '/settings', inMobileBrowser: true);
    await tester.tap(find.text(loc.settings_install));
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_install_done), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text(loc.settings_install));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('a page inside another app has to be opened in the browser', (
    tester,
  ) async {
    installBrowser.userAgent =
        'Mozilla/5.0 (Linux; Android 16; wv) FB_IAB/Orca';
    await open(tester, '/settings', inMobileBrowser: true);
    await tester.tap(find.text(loc.settings_install));
    await tester.pumpAndSettle();
    expect(find.text(loc.settings_install_in_app), findsOneWidget);
    await tester.tap(find.text(loc.invites_copy));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('the settings of the app do not mention the home screen', (
    tester,
  ) async {
    await open(tester, '/settings');
    expect(find.text(loc.settings_install), findsNothing);
  });

  testWidgets('language and theme apply at once and are remembered', (
    tester,
  ) async {
    await open(tester, '/settings');
    await tester.tap(find.text(loc.settings_theme));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.settings_theme_dark));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ListView))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text(loc.settings_language));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Magyar'));
    await tester.pumpAndSettle();
    expect(find.text(AppLocalizationsHu().settings_language), findsOneWidget);

    final saved = await DisplaySettings.load();
    expect(saved.locale, const Locale('hu'));
    expect(saved.themeMode, ThemeMode.dark);
  });

  testWidgets('a released app does not show developer texts', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NotConfiguredNotice(isRelease: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.service_unavailable), findsOneWidget);
    expect(find.text(loc.offlineNotice), findsNothing);
  });
}

class _FakeInstallBrowser implements InstallBrowser {
  /// The answers of the player to the windows that the browser can still show.
  List<bool> offers = [];

  @override
  String userAgent = 'Safari/604.1 Version/18.5 iPhone';

  @override
  bool get canPrompt => offers.isNotEmpty;

  @override
  Future<bool> prompt() async => offers.removeLast();
}
