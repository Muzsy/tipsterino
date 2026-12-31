import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';

import '../../domain/more_less_game.dart';

/// Puts the colours of a club into a drawing.
@immutable
class ClubColorMapper extends ColorMapper {
  const ClubColorMapper(this.main, this.second);

  /// Something with one colour, which has to be seen on the pitch.
  factory ClubColorMapper.visible(TeamColors colors) => ClubColorMapper(
    colors.main.computeLuminance() > 0.9 ? colors.second : colors.main,
    colors.second,
  );

  final Color main;
  final Color second;

  static const _main = Color(0xFF0A0B0C);
  static const _second = Color(0xFF0D0E0F);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => switch (color) {
    _main => main,
    _second => second,
    _ => color,
  };

  @override
  bool operator ==(Object other) =>
      other is ClubColorMapper && other.main == main && other.second == second;

  @override
  int get hashCode => Object.hash(main, second);
}

/// What a pile is made of. In some looks the topic or the club makes no difference.
typedef PileKind = ({AppLook look, String drawing, Color main, Color second});

PileKind pileKind(AppLook look, MoreLessTopic topic, String club) {
  final colors = TeamColors.of(club);
  final isClubs = look == AppLook.stands || look == AppLook.buttons;
  return (
    look: look,
    drawing: isClubs
        ? club
        : switch (topic) {
            MoreLessTopic.won ||
            MoreLessTopic.homeWon ||
            MoreLessTopic.awayWon => 'won',
            MoreLessTopic.drawn => 'drawn',
            MoreLessTopic.lost => 'lost',
            MoreLessTopic.points => 'points',
            _ => 'goal',
          },
    main: isClubs ? colors.main : Colors.white,
    second: isClubs ? colors.second : Colors.white,
  );
}

/// The pieces of a pile as images: an old phone is too slow to draw a hundred vector
/// drawings in every frame.
final pilePiecesProvider = FutureProvider.autoDispose
    .family<List<ui.Image>, PileKind>((ref, kind) async {
      final images = <ui.Image>[];
      ref.onDispose(() {
        for (final image in images) {
          image.dispose();
        }
      });
      final look = kind.look;
      final colors = ClubColorMapper(kind.main, kind.second);
      final loaders = <BytesLoader>[
        if (look == AppLook.buttons)
          SvgStringLoader(look.style.teamSvg(TeamColors.of(kind.drawing)))
        else if (look == AppLook.stands || kind.drawing == 'goal')
          for (var i = 0; i < 4; i++)
            SvgAssetLoader(
              look.moreLessAsset('goal_$i.svg'),
              colorMapper: colors,
            )
        else
          SvgAssetLoader(look.moreLessAsset('${kind.drawing}.svg')),
      ];
      for (final loader in loaders) {
        final info = await vg.loadPicture(loader, null);
        final scale = _pieceSize / info.size.longestSide;
        final recorder = ui.PictureRecorder();
        Canvas(recorder)
          ..scale(scale)
          ..drawPicture(info.picture);
        final picture = recorder.endRecording();
        images.add(
          await picture.toImage(
            (info.size.width * scale).ceil(),
            (info.size.height * scale).ceil(),
          ),
        );
        picture.dispose();
        info.picture.dispose();
      }
      return images;
    });

const _pieceSize = 96.0;

/// Where the pieces of a pile sit, from the bottom up, in a space of [size].
class PileLayout {
  PileLayout._(this.look, this.columns, this._isHexagonal);

  /// The largest pieces with which [highest] of them fit.
  factory PileLayout(AppLook look, MoreLessTopic topic, int highest) {
    final isRound =
        look != AppLook.arcade &&
        look != AppLook.stands &&
        (look == AppLook.buttons || pileKind(look, topic, '').drawing != 'won');
    for (var columns = 4; ; columns++) {
      final layout = PileLayout._(look, columns, isRound);
      if (layout.topOf(highest) >= 0 || columns == 12) return layout;
    }
  }

  static const size = Size(110, 188);

  final AppLook look;
  final int columns;

  /// Whether round pieces lie between those below them.
  final bool _isHexagonal;

  double get piece => size.width / columns;

  double get _rowHeight => _isHexagonal
      ? piece * 0.866
      : look == AppLook.stands
      ? piece * 0.86
      : piece;

  late final List<Offset> _places = [];
  int _rows = 0;

  /// The middle of a piece. A row does not fill up from one side to the other.
  Offset placeOf(int index) {
    while (_places.length <= index) {
      final row = _rows++;
      final isShort = _isHexagonal && row.isOdd;
      final count = isShort ? columns - 1 : columns;
      final order = [for (var i = 0; i < count; i++) i]
        ..sort((a, b) {
          final first = (a * 7 + row * 3) % count;
          final second = (b * 7 + row * 3) % count;
          return first == second ? a - b : first - second;
        });
      for (final column in order) {
        _places.add(
          Offset(
            piece * (column + 0.5 + (isShort ? 0.5 : 0)),
            size.height - piece / 2 - row * _rowHeight,
          ),
        );
      }
    }
    return _places[index];
  }

  /// The upper edge of a pile.
  double topOf(int count) =>
      count == 0 ? size.height : placeOf(count - 1).dy - piece / 2;
}

/// When each piece of a growing pile starts. It slows down near [mark], where the answer
/// is decided.
class PilePour {
  factory PilePour(AppLook look, int count, int mark) {
    final isLarge = count > 30;
    final starts = <double>[];
    var at = 90.0;
    for (var i = 1; i <= count; i++) {
      final near = max(0, 1 - (i - mark).abs() / 5);
      at += (isLarge ? 24 : 38) + near * (isLarge ? 85 : 95);
      starts.add(at);
    }
    // However many there are, nobody waits longer.
    final factor = at > _longest ? _longest / at : 1;
    return PilePour._(look, [for (final start in starts) start * factor]);
  }

  const PilePour._(this._look, this._starts);

  static const _longest = 1900.0;

  final AppLook _look;
  final List<double> _starts;

  double get _pieceTime => switch (_look) {
    AppLook.stickers => 430,
    AppLook.stands => 340,
    AppLook.buttons => 420,
    AppLook.comic => 400,
    AppLook.arcade => 300,
    AppLook.calm => 320,
  };

  Duration get duration =>
      Duration(milliseconds: ((_starts.lastOrNull ?? 90) + _pieceTime).round());

  /// How far a piece is on its way, from 0 to 1.
  double progressOf(int index, double milliseconds) =>
      ((milliseconds - _starts[index]) / _pieceTime).clamp(0, 1);

  /// How many have arrived.
  int landedAt(double milliseconds) => _starts
      .where((start) => start + _pieceTime * 0.55 <= milliseconds)
      .length;
}

/// A pile, whole or while it grows.
class PilePainter extends CustomPainter {
  PilePainter({
    required this.layout,
    required this.pieces,
    required this.count,
    this.pour,
    this.time,
  }) : super(repaint: time);

  final PileLayout layout;
  final List<ui.Image> pieces;
  final int count;

  /// With both of them it grows.
  final PilePour? pour;

  /// From 0 to 1.
  final Animation<double>? time;

  static double _between(double t, double from, double to, Curve curve) =>
      curve.transform(((t - from) / (to - from)).clamp(0, 1));

  /// Where a piece is on its way: how far from its place, its size and its angle.
  ({Offset offset, double width, double height, double angle}) _way(
    double t,
    int index,
    Offset place,
  ) {
    switch (layout.look) {
      case AppLook.stickers:
        final fall = _between(t, 0, 0.6, Curves.easeInCubic);
        final up = _between(t, 0.6, 0.78, Curves.easeOut);
        final down = _between(t, 0.78, 1, Curves.easeIn);
        return (
          offset: Offset(
            0,
            -(place.dy + 70) * (1 - fall) - 7 * (up - down).clamp(0, 1),
          ),
          width: 1,
          height: 1,
          angle: -220 * pi / 180 * (1 - t),
        );
      case AppLook.stands:
        final up = _between(t, 0, 0.55, Curves.easeOut);
        final down = _between(t, 0.55, 1, Curves.easeInOut);
        final size = 0.3 + 0.82 * up - 0.12 * down;
        return (
          offset: Offset(0, 16 - 25 * up + 9 * down),
          width: size,
          height: size,
          angle: 0,
        );
      case AppLook.buttons:
        final rest = 1 - Curves.easeOutCubic.transform(t);
        final side = index.isOdd ? 1 : -1;
        return (
          offset: Offset(60.0 * side, 200 - place.dy) * rest,
          width: 1 + 0.7 * rest,
          height: 1 + 0.7 * rest,
          angle: side * rest * 300 * pi / 180,
        );
      case AppLook.comic:
        final fall = _between(t, 0, 0.6, Curves.easeInCubic);
        final back = _between(t, 0.6, 0.8, Curves.easeOut);
        final rest = _between(t, 0.8, 1, Curves.easeInOut);
        return (
          offset: Offset(0, -(place.dy + 80) * (1 - fall)),
          width: 0.8 + 0.5 * fall - 0.38 * back + 0.08 * rest,
          height: 1.35 - 0.7 * fall + 0.47 * back - 0.12 * rest,
          angle: 0,
        );
      case AppLook.arcade:
        return (
          offset: Offset(0, -(place.dy + 20) * (1 - (t * 6).floor() / 6)),
          width: 1,
          height: 1,
          angle: 0,
        );
      case AppLook.calm:
        final size = Curves.easeOutCubic.transform(t);
        return (offset: Offset.zero, width: size, height: size, angle: 0);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (pieces.isEmpty) return;
    final pour = this.pour;
    final now =
        (time?.value ?? 1) * (pour?.duration.inMilliseconds.toDouble() ?? 0);
    final isStands = layout.look == AppLook.stands;
    // Fans stand close to each other, and those in front hide the bodies behind.
    final scale = switch (layout.look) {
      AppLook.stands => 1.22,
      AppLook.arcade => 1.08,
      _ => 1.0,
    };
    final paint = Paint()
      ..filterQuality = layout.look == AppLook.arcade
          ? FilterQuality.low
          : FilterQuality.medium;
    for (var i = 0; i < count; i++) {
      final index = isStands ? count - 1 - i : i;
      final progress = pour?.progressOf(index, now) ?? 1;
      if (progress == 0) continue;
      final image = pieces[index % pieces.length];
      final place = layout.placeOf(index);
      final way = progress == 1
          ? (offset: Offset.zero, width: 1.0, height: 1.0, angle: 0.0)
          : _way(progress, index, place);
      final angle =
          way.angle +
          (layout.look == AppLook.buttons ? index * 47 % 360 * pi / 180 : 0);
      final width = layout.piece * scale;
      final height = width * image.height / image.width;
      canvas
        ..save()
        ..translate(place.dx + way.offset.dx, place.dy + way.offset.dy)
        ..rotate(angle)
        ..scale(way.width, way.height)
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
          Rect.fromCenter(center: Offset.zero, width: width, height: height),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(PilePainter oldDelegate) =>
      layout.look != oldDelegate.layout.look ||
      layout.columns != oldDelegate.layout.columns ||
      pieces != oldDelegate.pieces ||
      count != oldDelegate.count ||
      pour != oldDelegate.pour ||
      time != oldDelegate.time;
}
