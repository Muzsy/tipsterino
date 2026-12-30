import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';

const _shape =
    'M28 30L60 12 150 8 196 26 210 70 206 176 214 214 22 216 14 160 20 96Z';

/// The duck of the first players in a block of ice with 0 to 2 [cracks].
class IceBlock extends StatelessWidget {
  const IceBlock({super.key, required this.cracks, required this.width});

  final int cracks;
  final double width;

  static const _size = Size(228, 224);

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    return SizedBox(
      width: width,
      height: width * _size.height / _size.width,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: _size,
          child: Stack(
            children: [
              _drawing('<path d="$_shape" fill="#a5e2fb"/>'),
              Positioned(
                left: 39,
                top: 48,
                width: 153,
                height: 162,
                child: SvgPicture.asset(
                  look.playAsset('og_duck'),
                  excludeFromSemantics: true,
                ),
              ),
              _drawing(_ice(look)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawing(String content) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 228 224">$content</svg>',
    width: _size.width,
    height: _size.height,
    excludeFromSemantics: true,
  );

  String _ice(AppLook look) {
    // The outline of the drawings of the look.
    final (line, width) = switch (look) {
      AppLook.stickers => ('#14204a', 4),
      AppLook.stands => ('#0e2a33', 4),
      AppLook.buttons => ('#5a2c0c', 4),
      AppLook.comic => ('#111111', 6),
      AppLook.arcade => ('#1c1440', 4),
      AppLook.calm => ('#3a0d1d', 2),
    };
    return '<path d="$_shape" fill="#8fdcff" fill-opacity=".34"/>'
        '<path d="M28 30L60 12 150 8 196 26 176 48 48 52Z" fill="#fff" fill-opacity=".6"/>'
        '<path d="M196 26L210 70 206 176 214 214 182 200 176 48Z" fill="#2a8fd0" fill-opacity=".35"/>'
        '<path d="M40 66L36 150M52 64L50 104" stroke="#fff" stroke-opacity=".85" stroke-width="7" stroke-linecap="round"/>'
        '<g fill="none" stroke="$line" stroke-width="$width" stroke-linejoin="round" stroke-linecap="round">'
        '<path d="$_shape"/>'
        '${cracks > 0 ? '<path d="M150 8L136 40 150 58 128 84 140 100"/>' : ''}'
        '${cracks > 1 ? '<path d="M206 150L172 142 158 158 132 146M128 84L100 78 84 96 60 92"/>' : ''}</g>';
  }
}

/// The pieces of the ice flying apart, with [progress] from 0 to 1.
class IceShardsPainter extends CustomPainter {
  IceShardsPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0 || t == 1) return;
    final paint = Paint()
      ..color = Color.fromRGBO(169, 229, 255, t < 0.7 ? 1 : (1 - t) / 0.3);
    final way = Curves.easeOut.transform(t);
    for (var i = 0; i < _count; i++) {
      final angle = i / _count * 2 * pi + 0.2;
      final distance = 120.0 + i * 37 % 70;
      final side = 18.0 + i * 13 % 22;
      canvas
        ..save()
        ..translate(
          size.width / 2 + cos(angle) * distance * way,
          size.height / 2 + (sin(angle) * distance - 30) * way,
        )
        ..rotate((i * 67 % 360 + 200) * pi / 180 * way)
        ..drawPath(
          Path()..addPolygon([
            Offset(-side * 0.3, -side / 2),
            Offset(side / 2, -side * 0.2),
            Offset(side * 0.15, side / 2),
            Offset(-side / 2, side * 0.2),
          ], true),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(IceShardsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
