import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/friends/presentation/widgets/profile_avatar.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_figure.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';

enum MoreLessPose { idle, think, win, lose }

/// A player who breathes, thinks, jumps for joy or hangs their head, the way the
/// current look draws them.
class MoreLessFigure extends StatefulWidget {
  const MoreLessFigure({
    super.key,
    required this.profile,
    this.pose = MoreLessPose.idle,
    this.isCaptain = false,
  });

  /// Null for the machine.
  final FriendProfile? profile;
  final MoreLessPose pose;
  final bool isCaptain;

  static const size = Size(120, 150);

  @override
  State<MoreLessFigure> createState() => _MoreLessFigureState();
}

class _MoreLessFigureState extends State<MoreLessFigure>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this);
  bool _isStill = true;
  String? _loaded;

  Duration get _pace => switch (widget.pose) {
    MoreLessPose.idle ||
    MoreLessPose.lose => const Duration(milliseconds: 1300),
    MoreLessPose.think => const Duration(milliseconds: 500),
    MoreLessPose.win => const Duration(milliseconds: 460),
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isStill = MediaQuery.disableAnimationsOf(context);
    _move();
    final look = AppSkin.of(context).look;
    final name = PenaltyFigure.nameOf(widget.profile);
    if (look.playsWithPieces || _loaded == '$look $name') return;
    _loaded = '$look $name';
    for (final pose in MoreLessPose.values) {
      precacheImage(
        AssetImage(look.moreLessAsset('${name}_${pose.name}.webp')),
        context,
        onError: (error, _) => debugPrint('A drawing of the quiz: $error'),
      );
    }
  }

  @override
  void didUpdateWidget(MoreLessFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pose != widget.pose) _move();
  }

  void _move() {
    if (_isStill) {
      _time.value = 0;
    } else {
      _time.repeat(reverse: true, period: _pace);
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    final isPiece = look.playsWithPieces;
    final figure = _figure(look);
    return ExcludeSemantics(
      child: FittedBox(
        child: SizedBox.fromSize(
          size: MoreLessFigure.size,
          child: AnimatedBuilder(
            animation: _time,
            child: figure,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_time.value);
              final jump = widget.pose == MoreLessPose.win ? t : 0.0;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 26 + 12 * jump,
                    right: 26 + 12 * jump,
                    bottom: -4,
                    height: 14,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: OvalBorder(),
                        color: SceneInk.shadow,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: _transform(t, isPiece: isPiece),
                      child: child,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Matrix4 _transform(double t, {required bool isPiece}) {
    final matrix = Matrix4.identity();
    switch (widget.pose) {
      case MoreLessPose.idle || MoreLessPose.lose when !isPiece:
      case MoreLessPose.idle:
        matrix.scaleByDouble(1 + 0.015 * t, 1 - 0.025 * t, 1, 1);
      case MoreLessPose.think:
        matrix.rotateZ((isPiece ? 7 : 2) * (2 * t - 1) * pi / 180);
      case MoreLessPose.win:
        // Pushes off the ground first.
        final squash = (1 - 4 * t).clamp(0, 1);
        matrix
          ..translateByDouble(0, -36 * t, 0, 1)
          ..rotateZ(isPiece ? 16 * t * pi / 180 : 0)
          ..scaleByDouble(1 + 0.07 * squash, 1 - 0.1 * squash, 1, 1);
      case MoreLessPose.lose:
        matrix.rotateZ(-24 * pi / 180);
    }
    return matrix;
  }

  Widget _figure(AppLook look) {
    final name = PenaltyFigure.nameOf(widget.profile);
    final profile = widget.profile;
    final isPiece = look.playsWithPieces;
    final isNeutral = name == 'neutral';
    final band = SvgPicture.asset(
      look.moreLessAsset('band.svg'),
      width: isPiece ? 44 : 25,
      excludeFromSemantics: true,
    );
    final headCenter = isPiece
        ? const Offset(60, 92)
        : Offset(
            widget.pose == MoreLessPose.think
                ? 65
                : widget.pose == MoreLessPose.lose
                ? 53
                : 60,
            (look == AppLook.stickers || look == AppLook.arcade ? 44 : 52) +
                (widget.pose == MoreLessPose.lose ? 11 : 0),
          );
    final headRadius = isPiece ? 50.0 : 31.0;
    // On the upper part of the right arm, which turns around the shoulder.
    final armAngle = switch (widget.pose) {
      MoreLessPose.idle => 0,
      MoreLessPose.think => profile == null ? -112 : -158,
      MoreLessPose.win => profile == null ? -112 : -142,
      MoreLessPose.lose => 12,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!isPiece || !isNeutral)
          Positioned.fill(
            child: Image.asset(
              look.moreLessAsset(
                '${name}_${isPiece ? 'idle' : widget.pose.name}.webp',
              ),
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
            ),
          ),
        if (isNeutral && profile != null)
          Positioned.fromRect(
            rect: Rect.fromCircle(center: headCenter, radius: headRadius),
            child: ProfileAvatar.wearing(
              profile: profile,
              look: null,
              radius: headRadius,
            ),
          ),
        if (widget.isCaptain)
          if (isPiece)
            Positioned(right: 0, bottom: 4, child: band)
          else
            Positioned.fill(
              child: Transform.rotate(
                angle: armAngle * pi / 180,
                origin: const Offset(83 - 60, 86 - 75),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 80,
                      top: 90,
                      child: Transform.rotate(angle: 0.35, child: band),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
