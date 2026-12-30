import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';

/// Something on a shelf of the changing room, to be put on by a tap.
class ShelfItem extends StatelessWidget {
  const ShelfItem({
    super.key,
    required this.label,
    this.isLabelShown = true,
    this.isChosen = false,
    this.isPlaque = false,
    this.isPale = false,
    this.note,
    this.noteIcon,
    this.tilt = 0,
    required this.onTap,
    required this.picture,
  });

  /// Below the picture, or only for a screen reader.
  final String label;
  final bool isLabelShown;
  final bool isChosen;

  /// Whether the picture itself is written on the ground, without anything else.
  final bool isPlaque;

  /// Of something that the user does not have yet.
  final bool isPale;

  /// Over the lower edge of the picture, with [noteIcon] before it.
  final String? note;
  final IconData? noteIcon;
  final double tilt;
  final VoidCallback onTap;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    final palette = AppSkin.of(context).palette;
    final decoration = switch ((isPlaque, isChosen)) {
      (true, true) => room.chosenPlaque,
      (true, false) => room.plaque,
      (false, true) => room.chosenTile,
      (false, false) => room.tile,
    };
    final ink = switch ((isPlaque, isChosen)) {
      (true, true) => room.onChosenPlaque,
      (true, false) => room.onPlaque,
      (false, true) => room.onChosenTile,
      (false, false) => room.onTile,
    };
    final textTheme = Theme.of(context).textTheme;
    final note = this.note;
    final picture = isPale
        ? Opacity(opacity: 0.45, child: this.picture)
        : this.picture;
    // As thick as the thickest border, so choosing it moves nothing.
    final border = decoration.border?.dimensions.along(Axis.vertical) ?? 0;
    final inset = 8 - border / 2;
    return Semantics(
      button: true,
      selected: isChosen,
      label: note == null ? label : '$label, $note',
      excludeSemantics: true,
      onTap: onTap,
      child: Transform.rotate(
        angle: tilt,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            // Not an Ink: that would cut off the shadow.
            DecoratedBox(
              decoration: decoration,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: decoration.borderRadius?.resolve(
                    Directionality.of(context),
                  ),
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: inset,
                      horizontal: math.max(inset - 4, 0),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      spacing: isPlaque ? 0 : 8,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            DefaultTextStyle.merge(
                              style: TextStyle(color: ink),
                              child: IconTheme.merge(
                                data: IconThemeData(color: ink),
                                child: picture,
                              ),
                            ),
                            if (note != null)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: isPlaque ? -18 : -6,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: _Note(note, icon: noteIcon),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (isLabelShown && !isPlaque)
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: textTheme.labelMedium?.copyWith(
                              color: ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (room.hasPeeledCorner && !isChosen && !isPlaque)
              Positioned(
                right: 0,
                top: 0,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: const Size.square(17),
                    painter: _PeeledCorner(
                      back: palette.cardBorder,
                      ground: room.shelf,
                    ),
                  ),
                ),
              ),
            if (isChosen)
              Positioned(
                right: -7,
                top: -8,
                child: IgnorePointer(
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.success,
                      border: Border.all(color: palette.card, width: 2.5),
                    ),
                    child: Icon(Icons.check, size: 18, color: palette.card),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: room.tag,
        borderRadius: AppSkin.of(context).style.controlRadius == 0
            ? null
            : BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          if (icon != null) Icon(icon, size: 13, color: room.onTag),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: room.onTag,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// A corner of a sticker that is lifted from its sheet.
class _PeeledCorner extends CustomPainter {
  const _PeeledCorner({required this.back, required this.ground});

  final Color back;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    canvas
      // Covers the round corner too.
      ..drawPath(
        Path()..addPolygon([
          Offset(-1, -2),
          Offset(w + 1, -2),
          Offset(w + 1, h),
        ], true),
        Paint()..color = ground,
      )
      ..drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(w, h)
          ..lineTo(7, h)
          ..quadraticBezierTo(0, h, 0, h - 7)
          ..close(),
        Paint()..color = back,
      );
  }

  @override
  bool shouldRepaint(_PeeledCorner old) =>
      old.back != back || old.ground != ground;
}
