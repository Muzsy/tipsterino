import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/l10n/app_localizations_hu.dart';
import 'package:tipsterino/src/features/profile/presentation/level_reward_labels.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/profile_pitch.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';

TaskBoard _board(int xp, {int level = 3, int from = 1000, int to = 1500}) =>
    TaskBoard(
      xp: xp,
      level: level,
      levelXp: from,
      nextLevelXp: to,
      tasks: const [],
    );

void main() {
  final loc = AppLocalizationsEn();
  final nextLevel = _board(1600, level: 4, from: 1500, to: 2100);

  Future<void> pump(
    WidgetTester tester,
    TaskBoard? board, {
    AppLook look = AppLook.stickers,
    bool isShown = true,
    bool hasMotion = true,
    VoidCallback? onTap,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.of(look, Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: !hasMotion),
        child: TickerMode(
          enabled: isShown,
          child: Scaffold(
            body: ProfilePitch(board: board, onTap: onTap),
          ),
        ),
      ),
    ),
  );

  testWidgets('tells what is missing, and a tap opens the levels', (
    tester,
  ) async {
    var taps = 0;
    await pump(tester, null, onTap: () => taps++);
    expect(find.textContaining('XP'), findsNothing);
    await pump(tester, _board(1350), onTap: () => taps++);
    await tester.pumpAndSettle();
    expect(find.text('150 XP to level 4'), findsOneWidget);
    await tester.tap(find.text('150 XP to level 4'), warnIfMissed: false);
    expect(taps, 1);
  });

  testWidgets('a new level is a goal, then the next one starts', (
    tester,
  ) async {
    await pump(tester, _board(1350));
    await tester.pumpAndSettle();
    await pump(tester, nextLevel);
    // The ball gets there.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(loc.profile_goal(4)), findsOneWidget);
    expect(find.text(loc.levelReached(4)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(loc.profile_goal(4)), findsNothing);
    expect(find.text('500 XP to level 5'), findsOneWidget);
  });

  testWidgets('a goal waits until the page is seen again', (tester) async {
    await pump(tester, _board(1350));
    await tester.pumpAndSettle();
    await pump(tester, nextLevel, isShown: false);
    await tester.pumpAndSettle();
    expect(find.text('150 XP to level 4'), findsOneWidget);
    await pump(tester, nextLevel);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(loc.levelReached(4)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('500 XP to level 5'), findsOneWidget);
  });

  testWidgets('of another player only the ground is seen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.of(AppLook.stickers, Brightness.light),
        home: const Scaffold(body: ProfilePitch.ofOther()),
      ),
    );
    expect(find.byType(InkWell), findsNothing);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('without animations there is no goal', (tester) async {
    await pump(tester, _board(1350), hasMotion: false);
    await tester.pumpAndSettle();
    await pump(tester, nextLevel, hasMotion: false);
    expect(find.text('500 XP to level 5'), findsOneWidget);
    expect(find.text(loc.levelReached(4)), findsNothing);
  });

  for (final look in AppLook.values) {
    testWidgets('is drawn in ${look.name}', (tester) async {
      await pump(tester, _board(1350), look: look);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  test('the Hungarian article follows the number', () {
    final hu = AppLocalizationsHu();
    for (final level in [5, 50, 59, 500, 1000]) {
      expect(hu.xpToLevel(20, level), 'Még 20 XP az $level. szintig');
    }
    for (final level in [2, 13, 15, 100, 105]) {
      expect(hu.xpToLevel(20, level), 'Még 20 XP a $level. szintig');
    }
  });
}
