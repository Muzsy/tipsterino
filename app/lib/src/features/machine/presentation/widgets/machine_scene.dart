import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/features/surprises/surprises.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/speech_bubble.dart';

/// The machine and what it says, with [player] on the other side.
class MachineScene extends StatelessWidget {
  const MachineScene({
    super.key,
    required this.line,
    this.isAnswer = false,
    this.juggles = false,
    this.onPoke,
    this.player,
  });

  final String line;

  /// Said to a poke. It may be longer, and is read out.
  final bool isAnswer;

  /// Keeps a ball in the air with its head.
  final bool juggles;

  /// See [Pokeable].
  final ValueChanged<int>? onPoke;
  final Widget? player;

  static const _widthWithPlayer = 280.0;
  static const _answerWidth = 176.0;

  @override
  Widget build(BuildContext context) {
    final robot = AppSkin.of(context).look.playAsset('robot_scene');
    final player = this.player;
    final width = player == null ? SceneCanvas.size.width : _widthWithPlayer;
    final robotLeft = width - SceneCanvas.size.width;
    final scene = SceneCanvas(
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
        if (juggles) Positioned(right: 36, top: 0, child: const _JuggledBall()),
        Positioned(
          left: isAnswer ? 4 : robotLeft + 6,
          top: 4,
          child: PopIn(
            key: ValueKey(line),
            delay: Duration(milliseconds: isAnswer ? 0 : 400),
            child: SpeechBubble(line, maxWidth: isAnswer ? _answerWidth : null),
          ),
        ),
      ],
    );
    return Semantics(
      liveRegion: isAnswer,
      label: isAnswer ? line : null,
      child: Pokeable(onPoke: onPoke, child: scene),
    );
  }
}

class _JuggledBall extends StatefulWidget {
  const _JuggledBall();

  @override
  State<_JuggledBall> createState() => _JuggledBallState();
}

class _JuggledBallState extends State<_JuggledBall>
    with SingleTickerProviderStateMixin {
  static const _size = 24.0;
  static const _height = 16.0;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _size + _height,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (_, child) {
        final time = _controller.value;
        return Transform.translate(
          // On its head at the start, thrown up from there.
          offset: Offset(0, _height * (1 - 4 * time * (1 - time))),
          child: Transform.rotate(angle: time * 2 * pi, child: child),
        );
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: SvgPicture.asset(
          AppSkin.of(context).look.ballAsset,
          width: _size,
          height: _size,
        ),
      ),
    ),
  );
}
