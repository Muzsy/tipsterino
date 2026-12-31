import 'package:flutter/material.dart';

import 'look_palette.dart';
import 'looks/arcade_look.dart';
import 'looks/buttons_look.dart';
import 'looks/calm_look.dart';
import 'looks/comic_look.dart';
import 'looks/stands_look.dart';
import 'looks/stickers_look.dart';
import 'team_colors.dart';

/// A look the user can choose in the settings. The screens and their layout are
/// the same in all of them; a look brings the colours, letters, corners and
/// drawings. How to add one: docs/architect/style_guide.md.
enum AppLook {
  stickers(stickersLook),
  stands(standsLook),
  buttons(buttonsLook),
  comic(comicLook),
  arcade(arcadeLook),
  calm(calmLook);

  const AppLook(this.style);

  final LookStyle style;

  /// Of an install that has not chosen yet.
  static const initial = AppLook.stickers;

  String get _folder => 'assets/looks/$name';

  /// Wide strip, cropped at its sides.
  String get bannerAsset => '$_folder/banner.svg';

  /// Behind the profile card of the home screen, which covers all but the top
  /// 40% in a narrow window. The other banners show enough up there.
  String get headerAsset => switch (this) {
    stickers || stands || calm => '$_folder/header.svg',
    buttons || comic || arcade => bannerAsset,
  };

  /// Tall picture beside a form in a wide window.
  String get panelAsset => '$_folder/panel.svg';

  /// Behind the avatar and the shirt in the changing room, 390 by 330. An image, so
  /// that nothing of it is drawn again while something moves in front of it.
  String get roomAsset => '$_folder/room.webp';

  /// White, for behind a scene. This and the next ones are images for the same reason,
  /// made by scripts/scene_images.mjs.
  String get patternAsset => '$_folder/pattern.webp';

  /// The pitch at the bottom of the profile card, which goes on to the right, and the
  /// goal on it.
  String get pitchAsset => '$_folder/pitch.webp';
  String get goalAsset => '$_folder/goal.webp';

  /// White, 150 by 56.
  String get signHangerAsset => '$_folder/sign_hanger.webp';

  /// To shuffle the outfit with.
  String get diceAsset =>
      this == arcade ? 'assets/play/dice_pixel.svg' : 'assets/play/dice.svg';

  /// A drawing of the Play tab, one of [playDrawings].
  String playAsset(String drawing) => '$_folder/play/$drawing.svg';

  /// `left`, `right` and `middle` are two players and what is between them;
  /// `robot` is the machine, `robot_scene` the same as part of a scene;
  /// `duck` is the TippDuck, `duck_small`
  /// the same for an icon, `duck_front` in flight and `duck_flat` on the glass;
  /// `duckling` has neither legs nor the end of its scarf, `DucklingParade` adds them.
  /// `gift` is a closed box.
  /// `og_duck`, `og_badge` and `og_badge_small` are those of the first players.
  static const playDrawings = [
    'left',
    'right',
    'middle',
    'robot',
    'robot_scene',
    'duck',
    'duck_small',
    'duck_front',
    'duck_flat',
    'duckling',
    'gift',
  ];

  /// A drawing of the penalty duel: `scene`, `goal`, or [penaltyFigures] with `_ready`,
  /// `_up` or `_foot`. Made by scripts/penalty_images.mjs.
  String penaltyAsset(String drawing) => '$_folder/penalty/$drawing.webp';

  /// `robot` is the machine, `neutral` a player without a head, for an avatar that
  /// has no drawing here.
  static const penaltyFigures = [
    'fox',
    'bear',
    'owl',
    'frog',
    'bunny',
    'cat',
    'robot',
    'neutral',
  ];

  /// A drawing of the quiz of piles: `scene.webp`, `back.svg`, `front.svg`, `band.svg`,
  /// the pieces of a pile, or [penaltyFigures] with `_idle`, `_think`, `_win` or `_lose`.
  /// Made by scripts/more_less_images.mjs.
  String moreLessAsset(String file) => '$_folder/more_less/$file';

  /// Whether a player is a round piece without a body, whose own avatar moves.
  bool get playsWithPieces => this == buttons || this == calm;

  String get ballAsset => playAsset('ball');

  /// Between two sides that have not played yet.
  String get versusAsset =>
      this == comic ? 'assets/play/versus.svg' : ballAsset;

  /// [key] is one of `ProfileAvatar.keys`; every look draws all of them.
  String avatarAsset(String key) => '$_folder/avatars/$key.svg';
}

/// The ground of a drawn scene, and the text on it. The same in both modes.
typedef SceneColors = ({Color ground, Color text});

/// What a look defines in code.
@immutable
class LookStyle {
  const LookStyle({
    required this.light,
    required this.dark,
    required this.displayFont,
    required this.bodyFont,
    required this.displayHeight,
    required this.cardRadius,
    required this.controlRadius,
    required this.cardBorderWidth,
    this.outlineWidth = 0,
    this.displayScale = 1,
    this.numberWeight = FontWeight.w800,
    required this.coin,
    required this.onCoin,
    required this.duck,
    required this.duckLine,
    required this.friendScene,
    required this.machineScene,
    required this.cupScene,
    required this.penaltyScene,
    required this.moreScene,
    required this.lessScene,
    required this.pileSign,
    required this.teamSvg,
    required this.teamAspectRatio,
    required this.teamHeight,
  });

  final LookPalette light;
  final LookPalette dark;

  /// Titles, buttons and big numbers. Needs weights 700 and 800.
  final String displayFont;

  /// Everything else. Needs weights 400, 600 and 700.
  final String bodyFont;

  /// Evens out fonts that run small or wide at the same size.
  final double displayScale;

  /// Of a number with an outline, in the display font. The regular one for a
  /// font without a bold cut: thickened, its 3 looks like an 8.
  final FontWeight numberWeight;

  /// Line height of titles.
  final double displayHeight;
  final double cardRadius;
  final double controlRadius;
  final double cardBorderWidth;

  /// Drawn line around main buttons and the hero box.
  final double outlineWidth;

  /// The TippCoin sign.
  final Color coin;
  final Color onCoin;

  /// The feathers of the TippDuck and the line around them, as in its drawings.
  final Color duck;
  final Color duckLine;

  /// Behind what is about playing with a friend, the machine, and a team or a cup.
  final SceneColors friendScene;
  final SceneColors machineScene;
  final SceneColors cupScene;

  /// Of the poster of the penalty duel.
  final SceneColors penaltyScene;

  /// The two answers of the quiz of piles, and its poster in the first one.
  final SceneColors moreScene;
  final SceneColors lessScene;

  /// The number under a pile; its frame has the colour of the number.
  final SceneColors pileSign;

  /// Draws a team in its colours, as SVG source.
  final String Function(TeamColors colors) teamSvg;

  /// Width of the drawing for a height of 1.
  final double teamAspectRatio;

  /// Height of the drawing on a match card.
  final double teamHeight;
}
