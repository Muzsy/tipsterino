import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/l10n/app_localizations_en.dart';
import 'package:tipsterino/src/core/settings/app_settings.dart';
import 'package:tipsterino/src/features/profile/domain/level_reward.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/level_chip.dart';
import 'package:tipsterino/src/features/profile/presentation/widgets/level_frame.dart';

void main() {
  final loc = AppLocalizationsEn();

  Future<void> pump(
    WidgetTester tester, {
    required int level,
    int enabled = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(
            (_) async => AppSettings({'level_rewards_enabled': enabled}),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                LevelFrame(level: level, child: const Text('avatar')),
                LevelChip(level),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('the reward of a level', () {
    expect(LevelReward.at(2), isNull);
    expect(LevelReward.at(3), LevelReward.substitute);
    expect(LevelReward.at(14), LevelReward.captain);
    expect(LevelReward.at(200), LevelReward.hallOfFame);
    expect(LevelReward.after(1), LevelReward.substitute);
    expect(LevelReward.after(10), LevelReward.playmaker);
    expect(LevelReward.after(50), isNull);
  });

  testWidgets('title and frame, and a tap shows the other titles', (
    tester,
  ) async {
    await pump(tester, level: 12);
    expect(find.byType(RewardFrame), findsOneWidget);
    await tester.tap(
      find.text('${loc.tasks_level(12)} · ${loc.level_title_captain}'),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.level_title_club_legend), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(3));
  });

  testWidgets('nothing on the first levels', (tester) async {
    await pump(tester, level: 2);
    expect(find.byType(RewardFrame), findsNothing);
    expect(find.text(loc.tasks_level(2)), findsOneWidget);
  });

  testWidgets('nothing while switched off', (tester) async {
    await pump(tester, level: 12, enabled: 0);
    expect(find.byType(RewardFrame), findsNothing);
    expect(find.text(loc.tasks_level(12)), findsOneWidget);
  });
}
