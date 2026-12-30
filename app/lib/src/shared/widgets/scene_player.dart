import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// Plays a short scene once; it ends as it is drawn, and a tap plays it again. With
/// animations switched off, or without [isPlaying], only its end is shown.
class ScenePlayer extends StatefulWidget {
  const ScenePlayer({
    super.key,
    required this.scene,
    required this.duration,
    this.isPlaying = true,
    this.radius,
    required this.builder,
  });

  /// What is shown. Another one starts playing.
  final Object scene;
  final Duration duration;
  final bool isPlaying;

  /// Of the corners. Null: the same as the cards.
  final double? radius;

  /// Builds the scene in [size]. The animation goes from 0 to 1.
  final Widget Function(BuildContext context, Animation<double> progress)
  builder;

  /// Of the drawings.
  static const size = Size(320, 190);

  @override
  State<ScenePlayer> createState() => _ScenePlayerState();
}

class _ScenePlayerState extends State<ScenePlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    _play();
  }

  void _play() {
    if (!widget.isPlaying || MediaQuery.disableAnimationsOf(context)) return;
    _progress.forward(from: 0);
  }

  @override
  void didUpdateWidget(ScenePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene != widget.scene) _play();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius;
    final scene = ClipRRect(
      borderRadius: radius == null
          ? AppSkin.of(context).cardRadius
          : BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: ScenePlayer.size.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: ScenePlayer.size,
            child: widget.builder(context, _progress),
          ),
        ),
      ),
    );
    if (!widget.isPlaying) return scene;
    return GestureDetector(
      excludeFromSemantics: true,
      onTap: _play,
      child: scene,
    );
  }
}
