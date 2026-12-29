import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/badges/presentation/widgets/badge_picture.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/state/level_looks_providers.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/level_chip.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/level_frame.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/look_editor.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/features/tasks/presentation/state/tasks_providers.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';

import '../support/fake_level_looks_repository.dart';
import '../support/fake_tasks_repository.dart';

void main() {
  final loc = AppLocalizationsEn();
  late FakeLevelLooksRepository repository;

  setUp(() => repository = FakeLevelLooksRepository());

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    int enabled = 1,
    String? userId,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'level_rewards_enabled': enabled}),
          ),
          levelLooksRepositoryProvider.overrideWithValue(repository),
          currentUserIdProvider.overrideWithValue(userId),
          tasksRepositoryProvider.overrideWithValue(
            FakeTasksRepository(
              const TaskBoard(
                xp: 1700,
                level: 6,
                levelXp: 1500,
                nextLevelXp: 2100,
                tasks: [],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget avatar(String id, {double radius = 20}) => ProfileAvatar(
    profile: FriendProfile(id: id, nickname: id),
    radius: radius,
  );

  group('LevelRewards', () {
    const highest = FrameChoice.highest();
    const LookChoice untouched = (
      frame: highest,
      title: highest,
      color: null,
      badges: [],
    );

    test('leaves out what this version does not know', () {
      expect(testRewards().rewards, hasLength(7));
    });

    test('the next level can give more than one thing', () {
      final next = testRewards().next;
      expect(next.map(loc.levelReward), [
        loc.level_reward_reaction(loc.feed_reaction_target),
        loc.level_reward_reaction(loc.feed_reaction_goal),
      ]);
      expect(testRewards(level: 50).next, isEmpty);
    });

    test('says how many badges can be pinned', () {
      String label(String code) => loc.levelReward(
        LevelReward.tryParse({'level': 2, 'kind': 'pin', 'code': code})!,
      );
      expect(label('pin_1'), 'You can pin a badge');
      expect(label('pin_2'), 'You can pin 2 badges');
    });

    test('the highest by itself, until something else is chosen', () {
      final rewards = testRewards();
      expect(rewards.wear(untouched).frame, LevelFrameKind.starter);
      final look = rewards.wear((
        frame: FrameChoice.of(LevelFrameKind.substitute),
        title: const FrameChoice.none(),
        color: FrameColor.blue,
        badges: [BadgeCode.comeback, BadgeCode.firstHit],
      ));
      expect(look.frame, LevelFrameKind.substitute);
      expect(look.title, isNull);
      expect(look.badges, [BadgeCode.comeback]);
    });

    test('goes on past the last frame', () {
      expect(testRewards(level: 50).wear(untouched).plate, isNull);
      final look = testRewards(level: 73).wear(untouched);
      expect(look.plate, 73);
      expect(loc.lookTitle(look), '${loc.level_title_hall_of_fame} 3');
    });
  });

  testWidgets('one call for the avatars of a screen, with their frames', (
    tester,
  ) async {
    repository.looks = {
      'a': const LevelLook(
        frame: LevelFrameKind.captain,
        color: FrameColor.rainbow,
        badges: [BadgeCode.firstHit],
      ),
      'c': const LevelLook(frame: LevelFrameKind.hallOfFame, plate: 123),
    };
    await pump(
      tester,
      Column(
        children: [
          avatar('a'),
          avatar('b'),
          avatar('c', radius: 40),
          avatar('a', radius: 12),
        ],
      ),
    );
    expect(repository.requests, [
      ['a', 'b', 'c'],
    ]);
    expect(find.byType(LevelRing), findsNWidgets(3));
    // Not on the smallest one.
    expect(find.byType(BadgePicture), findsOneWidget);
    // Takes up as much room as without a frame.
    expect(tester.getSize(find.byType(ProfileAvatar).first).width, 40);
  });

  testWidgets('nothing while switched off', (tester) async {
    await pump(
      tester,
      Column(
        children: [
          avatar('a'),
          const LevelChip(6, userId: 'a'),
        ],
      ),
      enabled: 0,
    );
    expect(repository.requests, isEmpty);
    expect(find.byType(ActionChip), findsNothing);
    expect(find.text(loc.tasks_level(6)), findsOneWidget);
  });

  testWidgets('the title is with the level, a tap shows what levels give', (
    tester,
  ) async {
    repository.looks = {
      'a': const LevelLook(
        title: LevelFrameKind.starter,
        badges: [BadgeCode.comeback],
      ),
    };
    await pump(tester, const LevelChip(6, userId: 'a'));
    expect(find.byTooltip(loc.badge_comeback), findsOneWidget);
    await tester.tap(
      find.text('${loc.tasks_level(6)} · ${loc.level_title_starter}'),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.level_reward_color('blue')), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(4));
  });

  testWidgets('the own rewards show the XP, another player\'s do not', (
    tester,
  ) async {
    for (final (userId, matcher) in [
      ('a', findsOneWidget),
      ('b', findsNothing),
    ]) {
      await pump(tester, const LevelChip(6, userId: 'a'), userId: userId);
      await tester.tap(find.text(loc.tasks_level(6)));
      await tester.pumpAndSettle();
      expect(find.text(loc.tasks_xp('1,700')), matcher);
      expect(find.text(loc.tasks_next_level('400')), matcher);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.text(loc.level_rewards_title), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('choosing what to wear', (tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    addTearDown(tester.view.reset);
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showLookEditor(
            context,
            profile: const FriendProfile(id: 'a', nickname: 'a'),
            rewards: repository.rewards!,
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final blue = find.widgetWithText(ChoiceChip, 'blue');
    expect(
      tester.getSize(
        find.descendant(of: blue, matching: find.byType(DecoratedBox)),
      ),
      const Size.square(20),
    );
    await tester.tap(blue);
    // The title, below the same names of the frames.
    await tester.tap(find.widgetWithText(ChoiceChip, loc.look_none).last);
    await tester.tap(find.widgetWithText(FilterChip, loc.badge_first_hit));
    // There is only one place.
    await tester.tap(find.widgetWithText(FilterChip, loc.badge_comeback));
    await tester.tap(find.text(loc.look_save));
    await tester.pumpAndSettle();

    final choice = repository.saved.single;
    expect(choice.frame, const FrameChoice.highest());
    expect(choice.title, const FrameChoice.none());
    expect(choice.color, FrameColor.blue);
    expect(choice.badges, [BadgeCode.comeback]);
    expect(find.text(loc.look_save), findsNothing);
  });
}
