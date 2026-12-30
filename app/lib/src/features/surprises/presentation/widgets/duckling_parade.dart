import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';

import '../surprise_texts.dart';

/// Three ducklings walk in, quack and walk out, with a name on the scarf of each.
/// Goes on the lower edge of a hero box. With animations switched off they stand
/// there for a while.
class DucklingParade extends StatefulWidget {
  const DucklingParade({super.key, required this.onDone});

  static const height = 112.0;

  /// When they are gone, or their drawing could not be loaded.
  final VoidCallback onDone;

  @override
  State<DucklingParade> createState() => _DucklingParadeState();
}

class _DucklingParadeState extends State<DucklingParade>
    with SingleTickerProviderStateMixin {
  late final _progress =
      AnimationController(
        vsync: this,
        duration: _ParadePainter.duration,
        // Switched off animations must not make it end at once.
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      });
  PictureInfo? _body;
  _Sprites? _sprites;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_progress.isAnimating && _body == null) _load();
  }

  Future<void> _load() async {
    final asset = AppSkin.of(context).look.playAsset('duckling');
    final PictureInfo body;
    try {
      body = await vg.loadPicture(SvgAssetLoader(asset), null);
    } catch (error) {
      debugPrint('The ducklings could not be loaded: $error');
      if (mounted) widget.onDone();
      return;
    }
    if (!mounted || _body != null) {
      body.picture.dispose();
      return;
    }
    setState(() => _body = body);
    _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    _sprites?.dispose();
    _body?.picture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = _body;
    if (body == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    var sprites = _sprites;
    if (sprites == null ||
        sprites.look != skin.look ||
        sprites.quack != loc.surprise_quack ||
        sprites.pixelRatio != ratio) {
      sprites?.dispose();
      _sprites = sprites = _Sprites(
        body: body,
        look: skin.look,
        names: loc.hiddenNames,
        quack: loc.surprise_quack,
        pixelRatio: ratio,
      );
    }
    return Semantics(
      container: true,
      liveRegion: true,
      label: loc.hiddenNames.join(', '),
      child: IgnorePointer(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ParadePainter(
            progress: _progress,
            sprites: sprites,
            ground: skin.palette.hero,
            isStill: MediaQuery.disableAnimationsOf(context),
          ),
        ),
      ),
    );
  }
}

/// The scarf, what is written on it, the line around it and the legs.
typedef _Scarf = ({
  Color scarf,
  Color text,
  Color line,
  Color leg,
  double width,
  double size,
});

/// A part of the picture, drawn once. [area] is where it goes.
typedef _Sprite = ({ui.Image image, Rect area});

/// The parts of the parade as images. Drawing the letters, the scarves and the
/// ducklings again in every frame would make the walk stutter.
class _Sprites {
  _Sprites({
    required this.body,
    required this.look,
    required List<String> names,
    required this.quack,
    required this.pixelRatio,
  }) {
    _letterings = [
      for (final name in names)
        _letters(look == AppLook.arcade ? name.toUpperCase() : name),
    ];
    tails = [
      for (final letters in _letterings)
        letters.fold(0.0, (sum, letter) => sum + letter.width) + 1,
    ];
  }

  final PictureInfo body;
  final AppLook look;
  final String quack;
  final double pixelRatio;

  static const _scarfEnd = 30.0;

  late final List<List<TextPainter>> _letterings;

  /// How far each scarf flies behind its duckling.
  late final List<double> tails;

  double _scale = 0;
  late List<_Sprite> ducklings;
  late _Sprite leg;
  late _Sprite bubble;

  /// Draws them for this size, if they are not yet.
  void prepare(double scale) {
    if (scale == _scale || scale <= 0) return;
    _disposeImages();
    _scale = scale;
    ducklings = [
      for (final (i, letters) in _letterings.indexed)
        _draw(Rect.fromLTRB(-tails[i] - 10, -10, 90, 90), (canvas) {
          canvas
            ..save()
            ..translate(-4, -6)
            ..drawPicture(body.picture)
            ..restore();
          _paintScarf(canvas, tails[i], letters);
        }),
    ];
    leg = _draw(const Rect.fromLTRB(-6, -6, 14, 15), _paintLeg);
    bubble = _drawBubble(scale);
  }

  _Sprite _draw(Rect area, void Function(Canvas canvas) paint) {
    final density = _scale * pixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(density)
      ..translate(-area.left, -area.top);
    paint(canvas);
    final picture = recorder.endRecording();
    final (width, height) = (
      (area.width * density).ceil(),
      (area.height * density).ceil(),
    );
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return (
      image: image,
      area: area.topLeft & Size(width / density, height / density),
    );
  }

  void _disposeImages() {
    if (_scale == 0) return;
    for (final sprite in [...ducklings, leg, bubble]) {
      sprite.image.dispose();
    }
    _scale = 0;
  }

  void dispose() {
    _disposeImages();
    for (final letter in _letterings.expand((letters) => letters)) {
      letter.dispose();
    }
  }

  _Scarf get _style => switch (look) {
    AppLook.stickers => (
      scarf: const Color(0xFFD2301B),
      text: SceneInk.white,
      line: const Color(0xFF14204A),
      leg: const Color(0xFFFF6B1A),
      width: 2.4,
      size: 15.5,
    ),
    AppLook.stands => (
      scarf: const Color(0xFFFF9478),
      text: const Color(0xFF0E2A33),
      line: const Color(0xFF0E2A33),
      leg: const Color(0xFFFF7D5E),
      width: 1.8,
      size: 19,
    ),
    AppLook.buttons => (
      scarf: const Color(0xFF1B6B3A),
      text: SceneInk.white,
      line: const Color(0xFF5A2C0C),
      leg: const Color(0xFFB3202C),
      width: 2.1,
      size: 15.5,
    ),
    AppLook.comic => (
      scarf: const Color(0xFFFF6FA3),
      text: SceneInk.speech,
      line: SceneInk.speech,
      leg: const Color(0xFFFF8A1F),
      width: 3.2,
      size: 15.5,
    ),
    AppLook.arcade => (
      scarf: const Color(0xFF4A2BD6),
      text: SceneInk.white,
      line: const Color(0xFF1C1440),
      leg: const Color(0xFFFF7A1A),
      width: 3,
      size: 19,
    ),
    AppLook.calm => (
      scarf: const Color(0xFFFFF4E2),
      text: const Color(0xFF7A1B3D),
      line: const Color(0xFF3A0D1D),
      leg: const Color(0xFFE0713A),
      width: 1.5,
      size: 15.5,
    ),
  };

  List<TextPainter> _letters(String name) => [
    for (final letter in name.characters)
      TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            fontFamily: look.style.displayFont,
            fontWeight: FontWeight.w800,
            fontSize: _style.size,
            height: 1,
            color: _style.text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
  ];

  void _paintLeg(Canvas canvas) {
    final leg = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 8)
      ..lineTo(7, 8);
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width;
    canvas
      ..drawPath(leg, line(_style.line, _style.width + 4))
      ..drawPath(leg, line(_style.leg, 4));
  }

  void _paintScarf(Canvas canvas, double tail, List<TextPainter> letters) {
    final style = _style;
    final start = -tail;
    final isPixel = look == AppLook.arcade;
    final quarter = isPixel ? 0.0 : (_scarfEnd - start) / 4;
    final bend = isPixel ? 0.0 : 5.0;
    final end = isPixel ? 20.0 : _scarfEnd;
    // One wave, at a height.
    Path wave(double y) => isPixel
        ? (Path()
            ..moveTo(start, y)
            ..lineTo(end, y))
        : (Path()
            ..moveTo(start, y)
            ..quadraticBezierTo(
              start + quarter,
              y - bend,
              start + 2 * quarter,
              y,
            )
            ..quadraticBezierTo(end - quarter, y + bend, end, y));
    final shape = wave(28)..lineTo(end, 49);
    if (isPixel) {
      shape.lineTo(start, 49);
    } else {
      shape
        ..quadraticBezierTo(end - quarter, 49 + bend, start + 2 * quarter, 49)
        ..quadraticBezierTo(start + quarter, 49 - bend, start, 49);
    }
    shape.close();
    final edge = Paint()
      ..color = style.line
      ..style = PaintingStyle.stroke
      ..strokeCap = isPixel ? StrokeCap.butt : StrokeCap.round
      ..strokeJoin = isPixel ? StrokeJoin.miter : StrokeJoin.round
      ..strokeWidth = style.width;
    final fringe = Paint()
      ..color = style.scarf
      ..strokeCap = edge.strokeCap
      ..strokeWidth = isPixel ? 4 : 2;
    for (final y in const [31.0, 36.0, 41.0, 46.0]) {
      final (from, to) = (Offset(start, y), Offset(start - 5, y));
      if (!isPixel) {
        canvas.drawLine(from, to, Paint.from(edge)..strokeWidth += 1.6);
      }
      canvas.drawLine(from, to, fringe);
    }
    canvas
      ..drawPath(shape, Paint()..color = style.scarf)
      ..drawPath(shape, edge);

    final line = wave(38.5).computeMetrics().single;
    final length = letters.fold(0.0, (sum, letter) => sum + letter.width);
    // In the middle of what the duckling does not cover.
    var at = (line.length - (isPixel ? 4 : 8) - length) / 2;
    for (final letter in letters) {
      final place = line.getTangentForOffset(at + letter.width / 2)!;
      canvas
        ..save()
        ..translate(place.position.dx, place.position.dy)
        ..rotate(-place.angle);
      letter.paint(canvas, Offset(-letter.width / 2, -letter.height / 2));
      canvas.restore();
      at += letter.width;
    }
  }

  _Sprite _drawBubble(double scale) {
    final text = TextPainter(
      text: TextSpan(
        text: quack,
        style: TextStyle(
          fontFamily: look.style.bodyFont,
          fontWeight: FontWeight.w700,
          fontSize: 14 / scale,
          height: 1.1,
          color: SceneInk.speech,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: text.width + 16,
        height: text.height + 7,
      ),
      Radius.circular(min(look.style.controlRadius, 12)),
    );
    final sprite = _draw(box.outerRect.inflate(2), (canvas) {
      canvas
        ..drawRRect(box, Paint()..color = SceneInk.white)
        ..drawRRect(
          box,
          Paint()
            ..color = SceneInk.speech
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    });
    text.dispose();
    return sprite;
  }
}

/// Worked out from the time alone, so a moment always looks the same.
class _ParadePainter extends CustomPainter {
  _ParadePainter({
    required this.progress,
    required this.sprites,
    required this.ground,
    required this.isStill,
  }) : super(repaint: progress);

  static const duration = Duration(milliseconds: 7600);

  /// Parts of the whole time: they have arrived, and they go on.
  static const _arrived = 0.34;
  static const _leaving = 0.68;

  /// Seconds of a step.
  static const _step = 0.36;

  final Animation<double> progress;
  final _Sprites sprites;
  final Color ground;
  final bool isStill;

  /// On the canvas of the drawing, where its left edge is 0.
  static const _bodyWidth = 76.0;
  static const _ground = 82.0;

  @override
  void paint(Canvas canvas, Size size) {
    final part = isStill ? (_arrived + _leaving) / 2 : progress.value;
    final seconds = part * duration.inMilliseconds / 1000;
    final fade = isStill
        ? 1.0
        : min(part / 0.06, (1 - part) / 0.05).clamp(0.0, 1.0);
    // What is written there makes room for them.
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.3],
          colors: [
            ground.withValues(alpha: 0),
            ground.withValues(alpha: fade),
          ],
        ).createShader(area),
    );

    final tails = sprites.tails;
    final total = tails.fold(0.0, (sum, tail) => sum + tail + _bodyWidth);
    final scale = min(0.86, (size.width - 16) / total);
    if (scale <= 0) return;
    sprites.prepare(scale);
    final width = total * scale;
    final way = part < _arrived
        ? part / _arrived - 1
        : part > _leaving
        ? (part - _leaving) / (1 - _leaving)
        : 0.0;
    final walks = way != 0;
    canvas
      ..save()
      ..clipRect(area)
      ..translate(
        (size.width - width) / 2 + way * (size.width + width) / 2,
        size.height - 8 - _ground * scale,
      )
      ..scale(scale);
    var x = 0.0;
    for (var i = 0; i < tails.length; i++) {
      x += tails[i];
      final swing = walks ? cos(seconds / _step * pi) : 0.0;
      canvas
        ..save()
        ..translate(x, 0)
        ..translate(38, _ground)
        ..rotate(swing * 5 * pi / 180)
        ..translate(-38, -_ground - (walks ? 1.5 * (1 - swing) : 0));
      _paintLeg(canvas, 27, swing);
      _paintLeg(canvas, 42, -swing);
      _paintSprite(canvas, sprites.ducklings[i]);
      final said = seconds - _arrived * 7.6 - 0.15 - i * 0.4;
      if (isStill || (said > 0 && said < 1.5)) {
        final grown = isStill
            ? 1.0
            : Curves.easeOutBack.transform(
                min(said / 0.3, (1.5 - said) / 0.3).clamp(0.0, 1.0),
              );
        canvas
          ..translate(44, -14)
          ..scale(grown);
        _paintSprite(canvas, sprites.bubble);
      }
      canvas.restore();
      x += _bodyWidth;
    }
    canvas.restore();
  }

  void _paintSprite(Canvas canvas, _Sprite sprite) => canvas.drawImageRect(
    sprite.image,
    Offset.zero &
        Size(sprite.image.width.toDouble(), sprite.image.height.toDouble()),
    sprite.area,
    Paint()..filterQuality = FilterQuality.medium,
  );

  void _paintLeg(Canvas canvas, double x, double swing) {
    canvas
      ..save()
      ..translate(x, 71)
      ..rotate(swing * 28 * pi / 180);
    _paintSprite(canvas, sprites.leg);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ParadePainter old) =>
      old.ground != ground || old.sprites != sprites;
}
