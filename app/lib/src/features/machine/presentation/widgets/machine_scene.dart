import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/speech_bubble.dart';

/// The machine and what it says, with [player] on the other side.
class MachineScene extends StatelessWidget {
  const MachineScene({super.key, required this.line, this.player});

  final String line;
  final Widget? player;

  static const _widthWithPlayer = 280.0;

  @override
  Widget build(BuildContext context) {
    final robot = AppSkin.of(context).look.playAsset('robot_scene');
    final player = this.player;
    final width = player == null ? SceneCanvas.size.width : _widthWithPlayer;
    final robotLeft = width - SceneCanvas.size.width;
    return SceneCanvas(
      width: width,
      drawings: [robot],
      children: [
        if (player != null)
          Positioned(
            left: 12,
            bottom: 12,
            child: PopIn(from: const Offset(-0.6, 0), child: player),
          ),
        Positioned(
          left: robotLeft,
          child: PopIn(
            from: const Offset(0.6, 0),
            child: SvgPicture.asset(robot, width: SceneCanvas.size.width),
          ),
        ),
        Positioned(
          left: robotLeft + 6,
          top: 4,
          child: PopIn(
            delay: const Duration(milliseconds: 400),
            child: SpeechBubble(line),
          ),
        ),
      ],
    );
  }
}
