import 'package:flutter/material.dart';

import 'app_look.dart';
import 'app_skin.dart';
import 'look_palette.dart';

/// How the changing room of a look is furnished: the hanger, the plate with the
/// name, and the shelves with the things on them. The background is
/// [AppLook.roomAsset].
@immutable
class RoomStyle {
  const RoomStyle._({
    required this.hanger,
    required this.signHanger,
    required this.shelfHanger,
    required this.hangerWidth,
    required this.plate,
    required this.onPlate,
    this.plateTilt = 0,
    required this.sign,
    required this.onSign,
    required this.shelf,
    required this.onShelf,
    this.dots,
    this.dotSpacing = 16,
    this.dotRadius = 1.5,
    required this.tile,
    required this.chosenTile,
    required this.onTile,
    Color? onChosenTile,
    this.tileTilts = const [0],
    this.hasPeeledCorner = false,
    required this.plaque,
    required this.chosenPlaque,
    required this.onPlaque,
    Color? onChosenPlaque,
    required this.tag,
    required this.onTag,
    required this.chosenPot,
  }) : onChosenTile = onChosenTile ?? onTile,
       onChosenPlaque = onChosenPlaque ?? onPlaque;

  factory RoomStyle.of(BuildContext context) {
    final skin = AppSkin.of(context);
    return RoomStyle.forLook(skin.look, skin.palette);
  }

  factory RoomStyle.forLook(AppLook look, LookPalette palette) =>
      switch (look) {
        AppLook.stickers => _stickers(palette),
        AppLook.stands => _stands(palette),
        AppLook.buttons => _buttons(palette),
        AppLook.comic => _comic(palette),
        AppLook.arcade => _arcade,
        AppLook.calm => _calm(palette),
      };

  /// Of the hanger in the room, on the profile card and on a shelf.
  final Color hanger;
  final Color signHanger;
  final Color shelfHanger;

  /// Of its wire, on a hanger 150 wide.
  final double hangerWidth;

  /// Behind the name in the room.
  final BoxDecoration plate;
  final Color onPlate;

  /// In radians, of the sign too.
  final double plateTilt;

  /// The sign on the profile card that leads to the room.
  final BoxDecoration sign;
  final Color onSign;

  final Color shelf;
  final Color onShelf;

  /// Of the pattern on the shelf. Null without one.
  final Color? dots;
  final double dotSpacing;
  final double dotRadius;

  /// Under a thing on the shelf.
  final BoxDecoration tile;
  final BoxDecoration chosenTile;
  final Color onTile;
  final Color onChosenTile;

  /// One after the other, in radians.
  final List<double> tileTilts;
  final bool hasPeeledCorner;

  /// Under a title on the shelf.
  final BoxDecoration plaque;
  final BoxDecoration chosenPlaque;
  final Color onPlaque;
  final Color onChosenPlaque;

  /// A short note on a tile, such as the level that gives it.
  final Color tag;
  final Color onTag;

  /// Around the chosen paint pot.
  final Color chosenPot;

  static const _navy = Color(0xFF14204A);
  static const _night = Color(0xFF0E2A33);
  static const _cream = Color(0xFFFFE6A8);
  static const _wood = Color(0xFFA8693F);
  static const _darkWood = Color(0xFF7B4A2B);
  static const _case = Color(0xFF8A4B1F);
  static const _darkCase = Color(0xFF5A2C0C);
  static const _felt = Color(0xFF1B6B3A);
  static const _gold = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF3CF6B), Color(0xFFD49A2C)],
  );
  static const _onGold = Color(0xFF3F1F08);
  static const _goldRing = Color(0xFFFFD75E);
  static const _black = Color(0xFF111111);
  static const _comicYellow = Color(0xFFFFE94A);
  static const _white = Color(0xFFFFFFFF);
  static const _neon = Color(0xFF5CF2A0);
  static const _screen = Color(0xFF120C2C);
  static const _violet = Color(0xFF4A2BD6);
  static const _brass = Color(0xFFE3C27E);
  static const _wine = Color(0xFF3A0D1D);

  static BoxShadow _drop(Color color, double y) =>
      BoxShadow(color: color, offset: Offset(0, y));
  static BorderRadius _round(double radius) => BorderRadius.circular(radius);

  static RoomStyle _stickers(LookPalette palette) {
    const shade = Color(0x4014204A);
    final plate = BoxDecoration(
      color: const Color(0xFFFFD02E),
      borderRadius: _round(12),
      boxShadow: [_drop(const Color(0x44000000), 3)],
    );
    return RoomStyle._(
      hanger: _navy,
      signHanger: _white,
      shelfHanger: palette.ink,
      hangerWidth: 5,
      plate: plate,
      onPlate: _navy,
      plateTilt: -0.026,
      sign: plate.copyWith(border: Border.all(color: _white, width: 3)),
      onSign: _navy,
      shelf: palette.tint,
      onShelf: palette.ink,
      dots: palette.cardBorder,
      tile: BoxDecoration(
        color: palette.card,
        borderRadius: _round(14),
        boxShadow: [_drop(shade, 3)],
      ),
      chosenTile: BoxDecoration(
        color: palette.card,
        borderRadius: _round(14),
        border: Border.all(color: palette.primary, width: 3),
        boxShadow: [_drop(shade, 5)],
      ),
      onTile: palette.ink,
      tileTilts: const [-0.028, 0.021, 0],
      hasPeeledCorner: true,
      plaque: BoxDecoration(
        color: palette.card,
        borderRadius: _round(12),
        border: Border.all(color: palette.cardBorder, width: 2),
      ),
      chosenPlaque: BoxDecoration(
        color: palette.card,
        borderRadius: _round(12),
        border: Border.all(color: palette.primary, width: 4),
      ),
      onPlaque: palette.ink,
      tag: palette.ink,
      onTag: palette.card,
      chosenPot: palette.link,
    );
  }

  static RoomStyle _stands(LookPalette palette) {
    // The board that the thing stands on.
    final board = [_drop(_darkWood, 10), _drop(_wood, 7)];
    const top = BorderRadius.vertical(top: Radius.circular(4));
    final plate = BoxDecoration(
      color: _cream,
      borderRadius: _round(4),
      boxShadow: [_drop(const Color(0x55000000), 3)],
    );
    return RoomStyle._(
      hanger: const Color(0xFFDBA774),
      signHanger: const Color(0xFFDBA774),
      shelfHanger: const Color(0xFFB9804E),
      hangerWidth: 7,
      plate: plate,
      onPlate: _night,
      sign: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5C3620), Color(0xFF4A2A18)],
        ),
        borderRadius: _round(4),
        border: Border.all(color: const Color(0xFFDBA774), width: 2.5),
        boxShadow: [_drop(const Color(0x55000000), 3)],
      ),
      onSign: _cream,
      shelf: palette.tint,
      onShelf: palette.ink,
      tile: BoxDecoration(
        color: palette.card,
        borderRadius: top,
        boxShadow: board,
      ),
      chosenTile: BoxDecoration(
        color: palette.card,
        border: Border.all(color: palette.primary, width: 3),
        borderRadius: top,
        boxShadow: board,
      ),
      onTile: palette.ink,
      plaque: plate,
      chosenPlaque: plate.copyWith(
        border: Border.all(color: palette.primary, width: 4),
      ),
      onPlaque: _night,
      tag: palette.ink,
      onTag: palette.card,
      chosenPot: palette.link,
    );
  }

  static RoomStyle _buttons(LookPalette palette) {
    final plate = BoxDecoration(
      gradient: _gold,
      borderRadius: _round(6),
      border: Border.all(color: _darkCase, width: 2),
    );
    // A hollow lined with felt.
    BoxDecoration hollow(Color edge) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(_felt, _black, 0.45)!, _felt],
        stops: const [0, 0.1],
      ),
      borderRadius: _round(8),
      border: Border.all(color: edge, width: 3),
    );
    return RoomStyle._(
      hanger: const Color(0xFFE6B93C),
      signHanger: const Color(0xFFE6B93C),
      shelfHanger: const Color(0xFFE6B93C),
      hangerWidth: 5,
      plate: plate,
      onPlate: _onGold,
      sign: plate.copyWith(
        boxShadow: [_drop(const Color(0x55000000), 3)],
        borderRadius: _round(20),
      ),
      onSign: _onGold,
      shelf: _case,
      onShelf: _white,
      tile: hollow(_darkCase),
      chosenTile: hollow(_goldRing),
      onTile: _white,
      plaque: plate,
      chosenPlaque: BoxDecoration(
        gradient: _gold,
        borderRadius: _round(6),
        border: Border.all(color: _white, width: 4),
      ),
      onPlaque: _onGold,
      tag: _white,
      onTag: _onGold,
      chosenPot: _goldRing,
    );
  }

  static RoomStyle _comic(LookPalette palette) {
    const shadow = [BoxShadow(color: _black, offset: Offset(4, 4))];
    BoxDecoration panel(Color color, {Color line = _black}) => BoxDecoration(
      color: color,
      borderRadius: _round(3),
      border: Border.all(color: line, width: 3),
      boxShadow: shadow,
    );
    final plate = BoxDecoration(
      color: _comicYellow,
      border: Border.all(color: _black, width: 3),
    );
    return RoomStyle._(
      hanger: _black,
      signHanger: _black,
      shelfHanger: palette.ink,
      hangerWidth: 7,
      plate: plate,
      onPlate: _black,
      plateTilt: -0.035,
      sign: plate.copyWith(boxShadow: shadow),
      onSign: _black,
      shelf: palette.ground,
      onShelf: palette.ink,
      dots: _white.withValues(
        alpha: palette.brightness == Brightness.light ? 0.5 : 0.08,
      ),
      dotSpacing: 14,
      dotRadius: 3,
      tile: panel(palette.card),
      chosenTile: panel(_comicYellow),
      onTile: palette.ink,
      onChosenTile: _black,
      plaque: panel(_white),
      chosenPlaque: panel(_comicYellow),
      onPlaque: _black,
      tag: palette.ink,
      onTag: palette.card,
      chosenPot: palette.link,
    );
  }

  static final RoomStyle _arcade = RoomStyle._(
    hanger: const Color(0xFF6FE3F5),
    signHanger: const Color(0xFF6FE3F5),
    shelfHanger: const Color(0xFF6FE3F5),
    hangerWidth: 5,
    plate: BoxDecoration(
      color: _screen,
      border: Border.all(color: _neon, width: 3),
    ),
    onPlate: _neon,
    sign: BoxDecoration(
      color: _screen,
      border: Border.all(color: _neon, width: 3),
      boxShadow: const [BoxShadow(color: Color(0x885CF2A0), blurRadius: 10)],
    ),
    onSign: _neon,
    shelf: const Color(0xFF1C1440),
    onShelf: _white,
    tile: BoxDecoration(
      color: const Color(0xFF2B1A78),
      border: Border.all(color: _violet, width: 3),
    ),
    chosenTile: BoxDecoration(
      color: const Color(0xFF3B23A0),
      border: Border.all(color: _neon, width: 4),
    ),
    onTile: _white,
    plaque: BoxDecoration(
      color: const Color(0xFF2B1A78),
      border: Border.all(color: _violet, width: 3),
    ),
    chosenPlaque: BoxDecoration(
      color: _screen,
      border: Border.all(color: _neon, width: 3),
    ),
    onPlaque: _white,
    onChosenPlaque: _neon,
    tag: _white,
    onTag: const Color(0xFF1C1440),
    chosenPot: _neon,
  );

  static RoomStyle _calm(LookPalette palette) {
    final card = BoxDecoration(color: palette.card, borderRadius: _round(18));
    final plaque = BoxDecoration(
      color: palette.card,
      borderRadius: _round(30),
      border: Border.all(color: const Color(0xFFC9A25A), width: 1.5),
    );
    return RoomStyle._(
      hanger: _brass,
      signHanger: _brass,
      shelfHanger: const Color(0xFFC9A25A),
      hangerWidth: 3.5,
      plate: BoxDecoration(
        color: _white,
        borderRadius: _round(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      onPlate: _wine,
      sign: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF3DDAA), _brass, Color(0xFFD2AC61)],
        ),
        borderRadius: _round(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            offset: Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      onSign: _wine,
      shelf: palette.ground,
      onShelf: palette.ink,
      tile: card,
      chosenTile: card.copyWith(
        border: Border.all(color: palette.primary, width: 3),
      ),
      onTile: palette.ink,
      plaque: plaque,
      chosenPlaque: plaque.copyWith(
        border: Border.all(color: palette.primary, width: 3),
      ),
      onPlaque: palette.ink,
      tag: palette.ink,
      onTag: palette.card,
      chosenPot: palette.link,
    );
  }
}
