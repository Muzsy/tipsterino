import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_look.dart';
import '../theme/app_skin.dart';
import 'pop_in.dart';

/// The ground of a scene with the pattern of the look, behind drawings.
class SceneGround extends StatelessWidget {
  const SceneGround({super.key, required this.colors, this.child});

  final SceneColors colors;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: ColoredBox(
      color: colors.ground,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              AppSkin.of(context).look.patternAsset,
              fit: BoxFit.cover,
              color: colors.text,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => CustomPaint(
                painter: _FallbackRaysPainter(colors.text),
                size: Size.infinite,
              ),
            ),
          ),
          ?child,
        ],
      ),
    ),
  );
}

/// Subtle burst rays drawn only if the look's pattern image fails to load.
class _FallbackRaysPainter extends CustomPainter {
  const _FallbackRaysPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.12);
    final center = Offset(size.width * 0.5, size.height * 0.55);
    final radius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    const rays = 12;
    const step = (math.pi * 2) / rays;
    for (var i = 0; i < rays; i++) {
      final start = i * step;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(start) * radius,
          center.dy + math.sin(start) * radius,
        )
        ..lineTo(
          center.dx + math.cos(start + step * 0.45) * radius,
          center.dy + math.sin(start + step * 0.45) * radius,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_FallbackRaysPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Drawings on the canvas that the scenes of every look share, as large as they
/// fit, on the lower edge.
class SceneCanvas extends StatefulWidget {
  const SceneCanvas({
    super.key,
    this.width,
    this.drawings = const [],
    required this.children,
  });

  static const size = Size(164, 136);

  /// When it has to be wider than the others.
  final double? width;

  /// The assets that have to be loaded before anything is shown. Without this
  /// what jumps in would have arrived before it can be seen.
  final List<String> drawings;
  final List<Widget> children;

  @override
  State<SceneCanvas> createState() => _SceneCanvasState();
}

class _SceneCanvasState extends State<SceneCanvas> {
  List<String>? _asked;
  List<String>? _loaded;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(SceneCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  Future<void> _load() async {
    final drawings = widget.drawings;
    if (listEquals(drawings, _asked)) return;
    _asked = drawings;
    try {
      await Future.wait([
        for (final drawing in drawings)
          SvgAssetLoader(drawing).loadBytes(context),
      ]);
    } catch (error) {
      // The picture itself shows that it is missing.
      debugPrint('Loading a scene failed: $error');
    }
    if (mounted && _asked == drawings) setState(() => _loaded = drawings);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FittedBox(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: widget.width ?? SceneCanvas.size.width,
        height: SceneCanvas.size.height,
        child: Stack(
          children: [
            if (widget.drawings.isEmpty || listEquals(_loaded, widget.drawings))
              ...widget.children,
          ],
        ),
      ),
    ),
  );
}

/// Two players of the current look against each other, [width] apart at most.
class FriendScene extends StatelessWidget {
  const FriendScene({super.key, this.width = 164, this.middle, this.right});

  /// At least as wide as the canvas.
  final double width;

  /// Between them, in the place of a ball.
  final Widget? middle;

  /// In the place of the second player.
  final Widget? right;

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    Widget drawing(String name) =>
        SvgPicture.asset(look.playAsset(name), width: SceneCanvas.size.width);
    return SceneCanvas(
      width: width,
      drawings: [
        for (final name in [
          'left',
          if (right == null) 'right',
          if (middle == null) 'middle',
        ])
          look.playAsset(name),
      ],
      children: [
        Positioned(
          left: 0,
          child: PopIn(from: const Offset(-0.6, 0), child: drawing('left')),
        ),
        Positioned(
          right: 0,
          child: PopIn(
            from: const Offset(0.6, 0),
            delay: const Duration(milliseconds: 100),
            child: right ?? drawing('right'),
          ),
        ),
        Positioned.fill(
          child: PopIn(
            delay: const Duration(milliseconds: 300),
            child: Center(child: middle ?? drawing('middle')),
          ),
        ),
      ],
    );
  }
}
