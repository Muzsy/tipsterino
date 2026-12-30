import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

import '../../domain/banner_calendar.dart';
import '../state/surprises_providers.dart';
import '../surprise_texts.dart';

/// The words of the day in the picture of the home screen, each look has its own
/// place for them. Goes over the picture and is cropped the same way.
class BannerWordsLayer extends ConsumerWidget {
  const BannerWordsLayer({super.key, required this.isWide});

  /// Whether the picture is the wide one, with the card on its left half.
  final bool isWide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(surprisesEnabledProvider)) return const SizedBox.shrink();
    final today = ref.watch(
      clockProvider.select((clock) {
        final now = clock.valueOrNull?.toLocal();
        return now == null ? null : DateTime(now.year, now.month, now.day);
      }),
    );
    if (today == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final words = loc.bannerCalendar.on(today);
    if (words == null) return const SizedBox.shrink();
    final look = AppSkin.of(context).look;
    // Only a decoration, like the picture itself.
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: BannerWordsPainter(
          look: look,
          words: words,
          bubble: words.isPlayers
              ? loc.surprise_cheer(
                  words.pieces[0],
                  words.pieces[1],
                  words.pieces[2],
                )
              : '${words.pieces[0]} ${words.pieces[1]}\n${words.pieces[2]}',
          records: loc.surprise_records,
          isWide: isWide,
        ),
      ),
    );
  }
}

/// Places are on the 1200 x 300 canvas of the pictures.
class BannerWordsPainter extends CustomPainter {
  const BannerWordsPainter({
    required this.look,
    required this.words,
    required this.bubble,
    required this.records,
    required this.isWide,
  });

  final AppLook look;
  final BannerWords words;

  /// All of it, in the two lines of a speech bubble.
  final String bubble;

  /// The title of the list of records.
  final String records;
  final bool isWide;

  static const _canvas = Size(1200, 300);

  /// What has to be seen of the wide picture, around its middle.
  static const _wideHeight = 196.0;
  static const _dark = Color(0xFF14204A);
  static const _night = Color(0xFF0E2A33);
  static const _black = Color(0xFF111111);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    // The same as BoxFit.cover, from the top in a narrow window.
    final scale = max(size.width / _canvas.width, size.height / _canvas.height);
    // Without the facts on the card the wide strip is too low for them.
    if (isWide && size.height < scale * _wideHeight) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(
        (size.width - _canvas.width * scale) / 2,
        isWide ? (size.height - _canvas.height * scale) / 2 : 0,
      )
      ..scale(scale);
    switch (look) {
      case AppLook.stickers:
        _paintStickers(canvas);
      case AppLook.stands:
        _paintBoards(canvas);
      case AppLook.buttons:
        _paintButtons(canvas);
      case AppLook.comic:
        _paintBubble(canvas);
      case AppLook.arcade:
        _paintRecords(canvas);
      case AppLook.calm:
        _paintPasses(canvas);
    }
    canvas.restore();
  }

  /// Above the animals of three stickers.
  void _paintStickers(Canvas canvas) {
    final places = isWide
        ? const [
            (765.0, 75.0, -6, 75.0, 27.0, 126.0),
            (945.0, 55.0, 7, 75.0, 27.0, 126.0),
            (1120.0, 85.0, -3, 42.0, 29.0, 62.0),
          ]
        : const [
            (500.0, 32.0, -4, 37.5, 13.0, 63.0),
            (582.5, 7.0, 3, 43.75, 16.0, 74.0),
            (682.5, 29.5, -6, 37.5, 13.0, 63.0),
          ];
    for (final (index, (x, y, turn, dx, dy, width)) in places.indexed) {
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(turn * pi / 180);
      _write(
        canvas,
        words.pieces[index],
        Offset(dx, dy),
        size: isWide ? 25 : 13,
        width: width,
        color: _dark,
      );
      canvas.restore();
    }
  }

  /// Held up by three of the fans.
  void _paintBoards(Canvas canvas) {
    final places = isWide
        ? const [
            (Rect.fromLTWH(757, 142, 116, 36), 4, [(815.0, 215.0)]),
            (
              Rect.fromLTWH(885, 150, 116, 36),
              -3,
              [(902.0, 232.0), (983.0, 232.0)],
            ),
            (Rect.fromLTWH(1099, 146, 92, 36), 4, [(1145.0, 230.0)]),
          ]
        : const [
            (
              Rect.fromLTWH(411, 14, 68, 24),
              -4,
              [(421.0, 68.0), (469.0, 68.0)],
            ),
            (Rect.fromLTWH(647, 18, 68, 24), 4, [(681.0, 108.0)]),
            (Rect.fromLTWH(734, 14, 60, 24), -3, [(768.0, 108.0)]),
          ];
    for (final (index, (board, turn, sticks)) in places.indexed) {
      final stick = Paint()
        ..color = const Color(0xFFD9B48A)
        ..strokeWidth = board.height / 6
        ..strokeCap = StrokeCap.round;
      for (final (x, y) in sticks) {
        canvas.drawLine(Offset(x, y), Offset(x, board.center.dy), stick);
      }
      canvas
        ..save()
        ..translate(board.center.dx, board.center.dy)
        ..rotate(turn * pi / 180);
      final sheet = Rect.fromCenter(
        center: Offset.zero,
        width: board.width,
        height: board.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(sheet, Radius.circular(board.height / 9)),
        Paint()..color = const Color(0xFFFFF4D6),
      );
      _write(
        canvas,
        words.pieces[index],
        Offset.zero,
        size: board.height * 0.86,
        width: board.width - board.height * 0.3,
        color: _night,
      );
      canvas.restore();
    }
  }

  /// Three more buttons on the pitch.
  void _paintButtons(Canvas canvas) {
    final (radius, places) = isWide
        ? (42.0, const [Offset(742, 226), Offset(880, 94), Offset(1008, 226)])
        : (37.0, const [Offset(454, 62), Offset(556, 48), Offset(662, 40)]);
    const colors = [
      (Color(0xFFF4F1E6), Color(0xFF1B6B3A)),
      (Color(0xFF1F4FA8), _white),
      (Color(0xFFF2B21C), Color(0xFF5A2C0C)),
    ];
    for (final (index, center) in places.indexed) {
      final (body, ink) = colors[index];
      Paint line(Color color, double width) => Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width;
      canvas
        ..drawCircle(
          center + const Offset(3, 5),
          radius,
          Paint()..color = const Color(0x47000000),
        )
        ..drawCircle(center, radius, Paint()..color = body)
        ..drawCircle(center, radius, line(const Color(0x59000000), 2))
        ..drawCircle(center, radius * 0.84, line(ink, 2))
        ..drawArc(
          Rect.fromCircle(center: center, radius: radius * 0.92),
          pi * 1.08,
          pi * 0.34,
          false,
          line(const Color(0xCCFFFFFF), 4),
        );
      _write(
        canvas,
        words.pieces[index],
        center,
        size: radius * 0.58,
        width: radius * 1.5,
        color: ink,
      );
    }
  }

  /// Said by one of the heroes.
  void _paintBubble(Canvas canvas) {
    final (place, scale) = isWide
        ? (const Offset(972, 84), 1.15)
        : (const Offset(476, 32), 1.0);
    final shape = Path()
      ..moveTo(-50, -27)
      ..lineTo(50, -27)
      ..quadraticBezierTo(58, -27, 58, -19)
      ..lineTo(58, 13)
      ..quadraticBezierTo(58, 21, 50, 21);
    if (isWide) {
      shape
        ..lineTo(44, 21)
        ..lineTo(62, 42)
        ..lineTo(24, 21);
    } else {
      shape
        ..lineTo(8, 21)
        ..lineTo(0, 38)
        ..lineTo(-12, 21);
    }
    shape
      ..lineTo(-50, 21)
      ..quadraticBezierTo(-58, 21, -58, 13)
      ..lineTo(-58, -19)
      ..quadraticBezierTo(-58, -27, -50, -27)
      ..close();
    canvas
      ..save()
      ..translate(place.dx, place.dy)
      ..scale(scale)
      ..drawPath(shape, Paint()..color = _white)
      ..drawPath(
        shape,
        Paint()
          ..color = _black
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3,
      );
    _write(
      canvas,
      bubble,
      const Offset(0, -3),
      size: 14.5,
      width: 106,
      color: _black,
    );
    canvas.restore();
  }

  /// A scoreboard in the night sky. All three players are the first.
  void _paintRecords(Canvas canvas) {
    final (place, scale) = isWide
        ? (const Offset(915, 46), 1.0)
        : (const Offset(525, 5), 1.0);
    const colors = [Color(0xFF5CF2A0), Color(0xFF6FE3F5), Color(0xFFFF7AC0)];
    canvas
      ..save()
      ..translate(place.dx, place.dy)
      ..scale(scale)
      ..drawRect(
        const Rect.fromLTWH(0, 0, 150, 92),
        Paint()..color = const Color(0xFF6A55C8),
      )
      ..drawRect(
        const Rect.fromLTWH(4, 4, 142, 84),
        Paint()..color = const Color(0xFF0D0826),
      );
    _write(
      canvas,
      records,
      const Offset(75, 17),
      size: 18,
      width: 134,
      color: const Color(0xFFFFE08A),
    );
    for (final (index, piece) in words.pieces.indexed) {
      final y = 36.0 + index * 19;
      final color = colors[index];
      final text = piece.toUpperCase();
      if (words.isPlayers) {
        for (final (part, x, width, side) in [
          ('1.', 12.0, 20.0, -1),
          (text, 30.0, 74.0, -1),
          ('999', 138.0, 28.0, 1),
        ]) {
          _write(
            canvas,
            part,
            Offset(x, y),
            size: 20,
            width: width,
            color: color,
            side: side,
          );
        }
      } else {
        _write(canvas, text, Offset(75, y), size: 20, width: 130, color: color);
      }
    }
    canvas.restore();
  }

  /// Beside the way of the ball, as if they had passed it on.
  void _paintPasses(Canvas canvas) {
    const gold = Color(0xFFE8C98A);
    if (isWide) {
      final way = Path()
        ..moveTo(772, 124)
        ..quadraticBezierTo(890, 290, 1120, 120);
      final dot = Paint()..color = _white;
      for (final part in way.computeMetrics()) {
        for (var at = 16.0; at < part.length; at += 16) {
          canvas.drawCircle(part.getTangentForOffset(at)!.position, 2, dot);
        }
      }
    }
    // Where the ball is, and from there the text: its middle or its end.
    final places = isWide
        ? const [
            (Offset(832.8, 184.8), Offset(0, 32), 0),
            (Offset(921.8, 208), Offset(0, 32), 0),
            (Offset(1026.4, 174.9), Offset(0, 32), 0),
          ]
        : const [
            (Offset(508, 68), Offset(-12, -8), 1),
            (Offset(582.5, 30.5), Offset(0, -15), 0),
            (Offset(653.1, 30.7), Offset(18, -15), 0),
          ];
    for (final (index, (ball, text, side)) in places.indexed) {
      canvas.drawCircle(ball, isWide ? 8 : 6, Paint()..color = gold);
      _write(
        canvas,
        words.pieces[index],
        ball + text,
        size: isWide ? 24 : 16,
        width: isWide ? 96 : 70,
        color: const Color(0xFFFFE9C4),
        side: side,
      );
    }
  }

  /// [at] is the middle of the text; with a [side] of -1 or 1 its left or right
  /// end. What is wider than [width] gets smaller.
  void _write(
    Canvas canvas,
    String text,
    Offset at, {
    required double size,
    required double width,
    required Color color,
    int side = 0,
  }) {
    TextPainter painter(double size) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: look.style.displayFont,
          fontWeight: FontWeight.w800,
          fontSize: size,
          height: 1.15,
          color: color,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    var line = painter(size);
    if (line.width > width) {
      final smaller = size * width / line.width;
      line.dispose();
      line = painter(smaller);
    }
    line
      ..paint(canvas, at - Offset(line.width * (side + 1) / 2, line.height / 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(BannerWordsPainter old) =>
      old.look != look ||
      old.bubble != bubble ||
      old.records != records ||
      old.isWide != isWide;
}
