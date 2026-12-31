import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/app/app.dart';
import 'package:tipsterino/src/core/clients/supabase_provider.dart';
import 'package:tipsterino/src/core/settings/display_settings.dart';
import 'package:tipsterino/src/features/auth/auth.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_figure.dart';
import 'package:tipsterino/src/features/play/presentation/widgets/play_game_tile.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/app_theme.dart';
import 'package:tipsterino/src/shared/theme/look_labels.dart';
import 'package:tipsterino/src/shared/theme/look_palette.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/challenge_card.dart';
import 'package:tipsterino/src/shared/widgets/ranking_row.dart';

double _contrast(Color a, Color b) {
  final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (lights.last + 0.05) / (lights.first + 0.05);
}

void main() {
  late AppLocalizations loc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    loc = await AppLocalizations.delegate.load(const Locale('en'));
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    final saved = await DisplaySettings.load();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDisplaySettingsProvider.overrideWithValue(saved),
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
            const SupabaseConfiguration(isConfigured: false),
          ),
        ],
        child: const TipsterinoApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await tester.pumpAndSettle();
  }

  AppSkin skin(WidgetTester tester) =>
      AppSkin.of(tester.element(find.text(loc.settings_look)));

  testWidgets('the chosen look is applied and kept after a restart', (
    tester,
  ) async {
    await pumpSettings(tester);
    expect(skin(tester).look, AppLook.stickers);

    await tester.tap(find.text(loc.settings_look));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.look_stands).last);
    await tester.pumpAndSettle();
    expect(skin(tester).look, AppLook.stands);

    await tester.pumpWidget(const SizedBox());
    await pumpSettings(tester);
    expect(skin(tester).look, AppLook.stands);
  });

  testWidgets('light and dark mode follow the setting', (tester) async {
    await pumpSettings(tester);
    expect(skin(tester).palette.brightness, Brightness.light);
    await tester.tap(find.text(loc.settings_theme));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.settings_theme_dark).last);
    await tester.pumpAndSettle();
    expect(skin(tester).palette.brightness, Brightness.dark);
  });

  for (final look in AppLook.values) {
    test('${look.name} has every drawing and a name for each avatar', () {
      expect(File(look.bannerAsset).existsSync(), isTrue);
      expect(File(look.panelAsset).existsSync(), isTrue);
      for (final drawing in AppLook.playDrawings) {
        expect(File(look.playAsset(drawing)).existsSync(), isTrue);
      }
      expect(File(look.ballAsset).existsSync(), isTrue);
      for (final drawing in [
        'scene',
        'goal',
        for (final figure in AppLook.penaltyFigures) ...[
          '${figure}_ready',
          '${figure}_up',
          '${figure}_dive',
          if (figure != 'neutral' || !look.playsWithPieces) '${figure}_foot',
        ],
      ]) {
        expect(
          File(look.penaltyAsset(drawing)).existsSync(),
          isTrue,
          reason: drawing,
        );
      }
      for (final file in [
        'scene.webp',
        'back.svg',
        'front.svg',
        'band.svg',
        // The buttons of the clubs are the pieces themselves.
        if (look != AppLook.buttons)
          for (var i = 0; i < 4; i++) 'goal_$i.svg',
        // Fans stand for anything.
        if (look != AppLook.buttons && look != AppLook.stands)
          for (final piece in ['won', 'drawn', 'lost', 'points']) '$piece.svg',
        for (final figure in AppLook.penaltyFigures)
          if (!look.playsWithPieces)
            for (final pose in MoreLessPose.values)
              '${figure}_${pose.name}.webp'
          else if (figure != 'neutral')
            '${figure}_idle.webp',
      ]) {
        expect(
          File(look.moreLessAsset(file)).existsSync(),
          isTrue,
          reason: file,
        );
      }
      for (final image in [
        look.roomAsset,
        look.patternAsset,
        look.pitchAsset,
        look.goalAsset,
        look.signHangerAsset,
      ]) {
        expect(File(image).existsSync(), isTrue, reason: image);
      }
      expect(File(look.diceAsset).existsSync(), isTrue);
      expect(loc.lookName(look), isNotEmpty);
      for (final key in ProfileAvatar.drawnKeys) {
        expect(File(look.avatarAsset(key)).existsSync(), isTrue, reason: key);
        expect(loc.avatarName(look, key), isNot(loc.avatar_monogram));
      }
    });

    test('${look.name} text on the scenes of the Play tab is readable', () {
      final style = look.style;
      for (final colors in [style.lessScene, style.pileSign]) {
        expect(
          _contrast(colors.text, colors.ground),
          greaterThanOrEqualTo(4.5),
        );
      }
      for (final scene in [
        style.friendScene,
        style.machineScene,
        style.cupScene,
        style.penaltyScene,
        style.moreScene,
      ]) {
        expect(_contrast(scene.text, scene.ground), greaterThanOrEqualTo(4.5));
        // And on a game, which has a little of the same colour.
        for (final palette in [look.style.light, look.style.dark]) {
          final card = Color.alphaBlend(
            scene.ground.withValues(alpha: PlayGameTile.tint),
            palette.card,
          );
          for (final text in [palette.ink, palette.muted]) {
            expect(_contrast(text, card), greaterThanOrEqualTo(4.5));
          }
        }
      }
    });

    for (final palette in [look.style.light, look.style.dark]) {
      test('${look.name} ${palette.brightness.name} text is readable in the '
          'changing room', () {
        final room = RoomStyle.forLook(look, palette);
        List<Color> colors(BoxDecoration decoration) =>
            decoration.gradient?.colors ?? [decoration.color!];
        for (final (name, text, backgrounds) in [
          ('plate', room.onPlate, colors(room.plate)),
          ('sign', room.onSign, colors(room.sign)),
          ('shelf', room.onShelf, [room.shelf]),
          ('tile', room.onTile, colors(room.tile)),
          ('chosen tile', room.onChosenTile, colors(room.chosenTile)),
          ('plaque', room.onPlaque, colors(room.plaque)),
          ('chosen plaque', room.onChosenPlaque, colors(room.chosenPlaque)),
          ('tag', room.onTag, [room.tag]),
        ]) {
          for (final background in backgrounds) {
            expect(
              _contrast(text, background),
              greaterThanOrEqualTo(4.5),
              reason: '$name on $background',
            );
          }
        }
      });

      test('${look.name} ${palette.brightness.name} text is readable', () {
        final LookPalette(:ground, :card, :raised, :tint) = palette;
        for (final (name, text, backgrounds) in [
          ('ink', palette.ink, [ground, card, raised, tint]),
          ('muted', palette.muted, [ground, card, raised]),
          ('link', palette.link, [ground, card, tint]),
          ('success', palette.success, [ground, card]),
          ('error', palette.error, [ground, card]),
          ('onPrimary', palette.onPrimary, [palette.primary]),
          ('onAccent', palette.onAccent, [palette.accent]),
          ('onHero', palette.onHero, [palette.hero]),
          ('heroFigure', palette.heroFigure, [palette.hero]),
          ('onBar', palette.onBar, [palette.bar]),
          ('onNav', palette.onNav, [palette.nav]),
          ('onNavSelected', palette.onNavSelected, [palette.navSelected]),
        ]) {
          for (final background in backgrounds) {
            expect(
              _contrast(text, background),
              greaterThanOrEqualTo(4.5),
              reason: '$name on $background',
            );
          }
        }
      });

      testWidgets('${look.name} ${palette.brightness.name} shows the ranking '
          'and challenge patterns', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.of(look, palette.brightness),
            home: Scaffold(
              body: Column(
                children: [
                  for (final isFeatured in [true, false])
                    ChallengeCard(
                      kind: 'Weekly challenge',
                      title: 'Predict three draws',
                      done: 2,
                      total: 3,
                      progressText: '2 of 3',
                      rewardText: '150 XP',
                      deadlineText: '2 days left',
                      isFeatured: isFeatured,
                    ),
                  const RankingRow(
                    place: 1,
                    avatar: SizedBox.square(dimension: 40),
                    name: 'A nickname that is far too long for a phone',
                    score: '1,240 XP',
                    isMe: true,
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('150 XP'), findsNWidgets(2));
      });
    }
  }

  test('avatars of the first version keep a drawing', () {
    expect(ProfileAvatar.shownKey('golden_mask'), 'owl');
    expect(ProfileAvatar.shownKey('arcade'), 'cat');
    expect(ProfileAvatar.shownKey('owl'), 'owl');
    for (final key in [null, 'neutral', 'no_such_avatar']) {
      expect(ProfileAvatar.shownKey(key), ProfileAvatar.monogramKey);
    }
  });

  test('the colour behind a club differs from the card', () {
    final clubs = [
      'Tottenham', // white and navy
      'Leeds', // white and blue
      'Newcastle', // black and white
      'Manchester City',
      'No such club',
    ];
    for (final look in AppLook.values) {
      for (final palette in [look.style.light, look.style.dark]) {
        for (final club in clubs) {
          expect(
            _contrast(TeamColors.of(club).fieldOn(palette.card), palette.card),
            greaterThan(1.2),
            reason: '$club, ${look.name} ${palette.brightness.name}',
          );
        }
      }
    }
  });

  test('clubs are found by the name the match source gives', () {
    expect(TeamColors.of('Ferencvarosi TC').pattern, TeamPattern.hoops);
    expect(TeamColors.of('Győri ETO FC'), same(TeamColors.of('Gyor')));
    // The longer name wins over "milan" and "inter" inside other words.
    expect(TeamColors.of('Inter'), isNot(same(TeamColors.of('AC Milan'))));
    expect(
      TeamColors.of('Manchester City'),
      isNot(same(TeamColors.of('Manchester United'))),
    );
    // The short names of the sample matches and the names of API-Football.
    for (final (short, full) in [
      ('Dortmund', 'Borussia Dortmund'),
      ('PSG', 'Paris Saint Germain'),
      ('Leipzig', 'RB Leipzig'),
      ('Leverkusen', 'Bayer Leverkusen'),
    ]) {
      expect(TeamColors.of(short), isNot(same(TeamColors.unknown)));
      expect(TeamColors.of(short), same(TeamColors.of(full)));
    }
    expect(TeamColors.of('Sporting CP'), isNot(same(TeamColors.unknown)));
    for (final (club, other) in [
      ('Sporting Kansas City', 'Sporting CP'),
      ('Inter Miami', 'Inter'),
      ('Internacional', 'Inter'),
      ('Atletico-MG', 'Atletico Madrid'),
      ('Queens Park Rangers', 'Rangers'),
      ('Newcastle Jets', 'Newcastle'),
      ('Dundee Utd', 'Dundee'),
    ]) {
      expect(TeamColors.of(club), isNot(same(TeamColors.unknown)));
      expect(TeamColors.of(club), isNot(same(TeamColors.of(other))));
    }
    expect(TeamColors.of('Winterthur'), isNot(same(TeamColors.of('Inter'))));
    expect(TeamColors.of('Winterberg'), same(TeamColors.unknown));
    expect(TeamColors.of(''), same(TeamColors.unknown));
  });
}
