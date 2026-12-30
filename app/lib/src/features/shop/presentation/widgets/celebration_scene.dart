import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/widgets/scene_player.dart';

import '../../domain/shop.dart';

/// A celebration that is a scene of its own, not only something in front of the
/// score. See `scripts/shop_art/scenes` for the drawings.
class CelebrationScene extends StatelessWidget {
  const CelebrationScene(
    this.celebration, {
    super.key,
    this.isPlaying = true,
    this.radius,
  });

  final ShopProduct celebration;

  /// Without it a picture of the scene is shown.
  final bool isPlaying;

  /// Of the corners. Null: the same as the cards.
  final double? radius;

  /// Whether [celebration] is one of these.
  static bool has(ShopProduct? celebration) => _scenes.containsKey(celebration);

  static final Map<ShopProduct, _Scene> _scenes = {
    ShopProduct.celebrationSnowballs: _Snowballs(),
    ShopProduct.celebrationPinata: _Pinata(),
    ShopProduct.celebrationTrophy: _Trophy(),
    ShopProduct.celebrationPumpkin: _Pumpkin(),
    ShopProduct.celebrationDucks: _Ducks(),
    ShopProduct.celebrationWave: _Wave(),
  };

  static const _duration = Duration(seconds: 6);

  static String _asset(String name) => 'assets/shop/scenes/$name.webp';

  @override
  Widget build(BuildContext context) {
    final scene = _scenes[celebration]!;
    return ScenePlayer(
      scene: celebration,
      duration: _duration,
      isPlaying: isPlaying,
      radius: radius,
      builder: (_, progress) => isPlaying
          ? _Stage(scene, progress)
          : Image.asset(
              _asset(scene.name),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              gaplessPlayback: true,
            ),
    );
  }
}

/// Loads the pictures of a scene, and draws it once all of them are there.
class _Stage extends StatefulWidget {
  const _Stage(this.scene, this.progress);

  final _Scene scene;
  final Animation<double> progress;

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  final _images = <String, ImageInfo>{};
  final _streams = <(ImageStream, ImageStreamListener)>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streams.isEmpty) _load();
  }

  @override
  void didUpdateWidget(_Stage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene == widget.scene) return;
    _clear();
    _load();
  }

  void _load() {
    for (final part in ['back', ...widget.scene.parts]) {
      final stream = AssetImage(
        CelebrationScene._asset('${widget.scene.name}_$part'),
      ).resolve(createLocalImageConfiguration(context));
      final listener = ImageStreamListener(
        (image, _) => setState(() {
          _images[part]?.dispose();
          _images[part] = image;
        }),
        onError: (error, _) => debugPrint('A celebration failed: $error'),
      );
      stream.addListener(listener);
      _streams.add((stream, listener));
    }
  }

  void _clear() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    _streams.clear();
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _images.length <= widget.scene.parts.length
      ? const SizedBox.expand()
      : CustomPaint(
          size: ScenePlayer.size,
          painter: _ScenePainter(widget.scene, {
            for (final MapEntry(:key, :value) in _images.entries)
              key: value.image,
          }, widget.progress),
        );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.images, this.progress)
    : super(repaint: progress);

  final _Scene scene;
  final Map<String, ui.Image> images;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final brush = _Brush(canvas, images);
    brush.draw('back', Offset.zero & size);
    scene.paint(
      brush,
      progress.value * CelebrationScene._duration.inMilliseconds / 1000,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.images != images;
}

/// Draws the pictures of a scene.
class _Brush {
  _Brush(this.canvas, this._images);

  final Canvas canvas;
  final Map<String, ui.Image> _images;

  /// The whole of [part], or a cell of it.
  void draw(
    String part,
    Rect to, {
    int columns = 1,
    int rows = 1,
    int column = 0,
    int row = 0,
    double opacity = 1,
  }) {
    final image = _images[part]!;
    final cell = Size(image.width / columns, image.height / rows);
    canvas.drawImageRect(
      image,
      Offset(column * cell.width, row * cell.height) & cell,
      to,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity),
    );
  }

  /// Draws with [center] as the origin.
  void at(
    Offset center,
    VoidCallback draw, {
    double scale = 1,
    double angle = 0,
    bool isMirrored = false,
  }) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle)
      ..scale(isMirrored ? -scale : scale, scale);
    draw();
    canvas.restore();
  }
}

/// How far something is that starts after [from] seconds and takes [length].
double _part(double seconds, double from, double length) =>
    ((seconds - from) / length).clamp(0, 1).toDouble();

double _radians(num degrees) => degrees * pi / 180;

/// Goes a bit over its end, then back.
const _jump = Cubic(0.2, 1.5, 0.4, 1);

/// The places are those of a drawing of [ScenePlayer.size].
sealed class _Scene {
  const _Scene(this.name, this.parts);

  /// The names of the pictures start with it.
  final String name;

  /// The pictures beside the background.
  final List<String> parts;

  void paint(_Brush brush, double seconds);
}

/// Snowballs hit the glass and run down on it.
class _Snowballs extends _Scene {
  _Snowballs() : super('snowballs', ['splats', 'drip']);

  static const _hits = [
    (Offset(78, 64), 1.25),
    (Offset(226, 50), 1.05),
    (Offset(160, 112), 1.5),
    (Offset(52, 140), 0.9),
    (Offset(270, 130), 1.15),
    (Offset(118, 28), 0.75),
    (Offset(206, 158), 0.8),
  ];

  @override
  void paint(_Brush brush, double seconds) {
    for (final (i, (place, scale)) in _hits.indexed) {
      final hit = _part(seconds, 0.15 + i * 0.3, 0.32);
      if (hit == 0) continue;
      final size = _jump.transform(hit);
      final drip = Curves.easeIn.transform(_part(seconds, 0.5 + i * 0.3, 2.4));
      brush.at(place, scale: scale, () {
        brush.at(
          Offset.zero,
          scale: max(0.01, size),
          angle: _radians(50) * (1 - size),
          () => brush.draw(
            'splats',
            const Rect.fromLTWH(-50, -50, 100, 100),
            columns: 4,
            column: i % 4,
          ),
        );
        if (drip > 0) {
          brush.draw('drip', Rect.fromLTWH(-10, 16, 32, 40 * drip));
        }
      });
    }
  }
}

/// It swings, breaks in two, and the sweets fly out.
class _Pinata extends _Scene {
  _Pinata() : super('pinata', ['left', 'right', 'sweets']);

  static const _breaksAt = 1.6;
  static const _count = 30;

  @override
  void paint(_Brush brush, double seconds) {
    final flight = _part(seconds, _breaksAt, 0.9);
    if (flight > 0) {
      final way = Curves.easeOutCubic.transform(flight);
      // Then they float a little.
      final fall = 5 * sin(max(0, seconds - _breaksAt - 0.9) * 1.6);
      for (var i = 0; i < _count; i++) {
        final angle = i / _count * 2 * pi;
        final distance = 60 + (i * 137 + i * i * 31) % 80;
        final end = Offset(
          160 + distance * 1.5 * cos(angle),
          116 + distance * 0.72 * sin(angle),
        );
        final isResting = seconds >= CelebrationScene._duration.inSeconds;
        brush.at(
          Offset.lerp(const Offset(160, 80), end, way)! +
              Offset(0, isResting ? 0 : fall * (i.isEven ? 1 : -1)),
          angle: _radians(i * 53) + (1 - way) * 4,
          () => brush.draw(
            'sweets',
            const Rect.fromLTWH(-20, -20, 40, 44),
            columns: 5,
            rows: 3,
            column: i % 5,
            row: i % 3,
            opacity: min(1, flight * 5),
          ),
        );
      }
    }
    // Hit three times, and each time it swings wider.
    final swing = seconds < _breaksAt
        ? sin(seconds / _breaksAt * 3 * pi) * 9 * (1 + seconds)
        : 5 * sin((seconds - _breaksAt) * 4) * exp(-(seconds - _breaksAt));
    final open = _jump.transform(_part(seconds, _breaksAt, 0.5));
    brush.at(const Offset(160, 0), angle: _radians(swing), () {
      brush.canvas.drawLine(
        Offset.zero,
        const Offset(0, 34),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..strokeWidth = 3,
      );
      for (final (part, side) in [('left', -1), ('right', 1)]) {
        // The drawing is of the open one.
        brush.at(
          Offset(-14.0 * side * (1 - open) + 14 * side, 74),
          angle: _radians(16 * side * (1 - open)),
          () => brush.draw(
            part,
            Rect.fromLTWH(side < 0 ? -56 : -24, -54, 80, 110),
          ),
        );
      }
    });
  }
}

/// The cup is lifted over the fans.
class _Trophy extends _Scene {
  _Trophy() : super('trophy', ['cup', 'fans_back', 'fans_front']);

  static const _gold = [
    Color(0xFFFFD02E),
    Color(0xFFFFF0A8),
    Color(0xFFE6A01E),
    Color(0xFFFFFFFF),
  ];

  @override
  void paint(_Brush brush, double seconds) {
    final rays = Path();
    for (var i = 0; i < 12; i++) {
      final angle = _radians(i * 30) + seconds * 0.45;
      rays.addPolygon([
        Offset.zero,
        Offset.fromDirection(angle, 330),
        Offset.fromDirection(angle + 0.26, 330),
      ], true);
    }
    brush.at(
      const Offset(160, 74),
      () =>
          brush.canvas.drawPath(rays, Paint()..color = const Color(0x47FFE94A)),
    );
    final lift = const Cubic(
      0.2,
      1.3,
      0.4,
      1,
    ).transform(_part(seconds, 0.3, 1));
    brush.draw('cup', Rect.fromLTWH(90, 4 + 150 * (1 - lift), 140, 210));
    for (final (part, late) in [('fans_back', 0.0), ('fans_front', 0.25)]) {
      // They jump for a while.
      final jump = seconds < 5 ? sin((seconds + late) * 2 * pi).abs() * 7 : 0.0;
      brush.draw(part, Rect.fromLTWH(-12, 140 - jump, 344, 80));
    }
    for (var i = 0; i < 60; i++) {
      final fall = Curves.easeIn.transform(
        _part(seconds, 0.8 + i % 9 * 0.12, 2.2),
      );
      if (fall == 0) continue;
      final place = Offset(
        ((i * 137 + i * i * 31) % 320).toDouble(),
        (i * 61 + i * i * 31) % 176 - 200 * (1 - fall),
      );
      brush.at(
        place,
        angle: _radians(i * 37) + (1 - fall) * 8,
        () => brush.canvas.drawRect(
          const Rect.fromLTWH(-2.5, -4.5, 5, 9),
          Paint()..color = _gold[i % 4],
        ),
      );
    }
  }
}

/// It rises before the moon, lights up, and the bats fly out.
class _Pumpkin extends _Scene {
  _Pumpkin() : super('pumpkin', ['off', 'on', 'bat']);

  static const _bats = [
    (Offset(50, 40), 1.3),
    (Offset(96, 22), 0.9),
    (Offset(262, 34), 1.4),
    (Offset(222, 18), 0.8),
    (Offset(282, 92), 1.0),
    (Offset(40, 104), 0.9),
    (Offset(160, 14), 1.0),
  ];

  @override
  void paint(_Brush brush, double seconds) {
    final rise = const Cubic(
      0.2,
      1.4,
      0.4,
      1,
    ).transform(_part(seconds, 0.2, 0.7));
    // The light flickers first.
    final light = seconds - 1.2;
    final isLit =
        light > 0.75 ||
        (light > 0.15 && light < 0.3) ||
        light > 0.45 && light < 0.6;
    brush.draw(
      isLit ? 'on' : 'off',
      Rect.fromLTWH(66, 10 + 180 * (1 - rise), 188, 170),
    );
    for (final (i, (place, scale)) in _bats.indexed) {
      final flight = _part(seconds, 2 + i * 0.09, 1);
      if (flight == 0) continue;
      final way = Curves.easeOut.transform(flight);
      // Their wings beat until the end.
      final beat = seconds < 5.6 ? 0.8 + 0.2 * cos(seconds * 14 + i) : 1.0;
      brush.at(
        Offset.lerp(const Offset(160, 120), place, way)! +
            Offset(0, 3 * sin((6 - seconds) * 3 + i) * (seconds < 6 ? 1 : 0)),
        scale: scale * (0.1 + 0.9 * way),
        () => brush.draw(
          'bat',
          Rect.fromLTWH(-30 * beat, -16, 60 * beat, 30),
          opacity: min(1, flight * 4),
        ),
      );
    }
  }
}

/// It rains ducks.
class _Ducks extends _Scene {
  _Ducks() : super('ducks', ['duck']);

  /// The place, the width, whether it looks to the left, and how it leans.
  static const _ducks = [
    (Offset(40, 120), 54, false, -6),
    (Offset(112, 112), 46, true, 8),
    (Offset(182, 116), 56, false, 4),
    (Offset(262, 118), 60, true, -4),
    (Offset(74, 148), 66, true, 6),
    (Offset(150, 146), 74, false, -8),
    (Offset(226, 152), 70, false, 10),
    (Offset(296, 154), 60, true, 0),
    (Offset(20, 166), 58, false, 8),
    (Offset(112, 52), 44, false, -24),
    (Offset(206, 40), 50, true, 22),
    (Offset(52, 64), 38, true, 16),
    (Offset(272, 72), 40, false, -18),
    (Offset(160, 78), 34, false, 30),
  ];

  @override
  void paint(_Brush brush, double seconds) {
    for (final (i, (place, width, isMirrored, lean)) in _ducks.indexed) {
      final start = 0.1 + i * 5 % 14 * 0.17;
      final fall = Curves.easeInQuad.transform(_part(seconds, start, 0.7));
      if (fall == 0) continue;
      final bounce = _part(seconds, start + 0.7, 0.45);
      brush.at(
        place + Offset(0, -240 * (1 - fall) - 16 * sin(bounce * pi)),
        scale: width / 138,
        angle: _radians(lean),
        isMirrored: isMirrored,
        () => brush.draw('duck', const Rect.fromLTWH(-69, -62, 138, 123)),
      );
    }
  }
}

/// The wave goes round the stand three times.
class _Wave extends _Scene {
  _Wave() : super('wave', ['fans']);

  static const _rows = [
    Color(0xFF21407F),
    Color(0xFF1C3872),
    Color(0xFF173064),
    Color(0xFF122856),
  ];
  static const _seats = 14;

  @override
  void paint(_Brush brush, double seconds) {
    for (final (row, color) in _rows.indexed) {
      final top = 72.0 + row * 32;
      brush.canvas.drawRect(
        Rect.fromLTWH(0, top, 320, 40),
        Paint()..color = color,
      );
      for (var seat = 0; seat < _seats; seat++) {
        // At the end the wave stands still in the middle.
        final phase = seconds / 1.9 - seat / _seats * 1.05 - row * 0.05;
        final up = max(0.0, sin(phase * 2 * pi));
        final isUp = up > 0.35;
        brush.draw(
          'fans',
          Rect.fromLTWH(
            seat * 24 + row % 2 * 12 - 16,
            top + 2 - 20 + 8 - 24 * up,
            32,
            56,
          ),
          columns: _seats,
          rows: 8,
          column: seat,
          row: row + (isUp ? 4 : 0),
        );
      }
    }
  }
}
