import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/speech_bubble.dart';

import '../../domain/penalty_duel.dart';
import 'penalty_figure.dart';

/// The goal from behind the ball. With a [kick] it plays it once and then calls
/// [onKicked]; without one the user can choose with [onChosen].
class PenaltyScene extends StatefulWidget {
  const PenaltyScene({
    super.key,
    required this.me,
    required this.opponent,
    required this.isMine,
    this.kick,
    this.onKicked,
    this.onChosen,
    this.role,
    this.talk,
  });

  final FriendProfile me;

  /// Null for the machine.
  final FriendProfile? opponent;

  /// Whether the user shoots.
  final bool isMine;
  final PenaltyKick? kick;
  final VoidCallback? onKicked;
  final ValueChanged<PenaltyDirection>? onChosen;

  /// What the user is now, in large letters.
  final String? role;

  /// What the opponent says.
  final String? talk;

  static const size = Size(390, 400);
  static const maxWidth = 620.0;

  /// How long a kick is on screen: the ball flies, then the result stays.
  static const _flight = Duration(milliseconds: 700);
  static const _result = Duration(milliseconds: 1000);

  @override
  State<PenaltyScene> createState() => _PenaltySceneState();
}

class _PenaltySceneState extends State<PenaltyScene>
    with TickerProviderStateMixin {
  late final _flight = AnimationController(
    vsync: this,
    duration: PenaltyScene._flight,
  );
  Timer? _rest;
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _flight.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      setState(() {});
      _showResult();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    _start();
    final look = AppSkin.of(context).look;
    for (final profile in [widget.me, widget.opponent]) {
      final name = PenaltyFigure.nameOf(profile);
      for (final pose in PenaltyPose.values) {
        // The one without a head has no foot where the avatar itself plays.
        if (name == 'neutral' && look.playsWithPieces) continue;
        precacheImage(
          AssetImage(look.penaltyAsset('${name}_${pose.name}')),
          context,
          onError: (error, _) => debugPrint('A penalty drawing: $error'),
        );
      }
    }
  }

  @override
  void didUpdateWidget(PenaltyScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kick?.turn != widget.kick?.turn) _start();
  }

  /// Long enough to be read, animated or not.
  void _showResult() =>
      _rest = Timer(PenaltyScene._result, () => widget.onKicked?.call());

  void _start() {
    final isStill = MediaQuery.disableAnimationsOf(context);
    _rest?.cancel();
    if (widget.kick == null) {
      _flight.reset();
      if (!isStill) _idle.repeat(reverse: true);
      return;
    }
    _idle.stop();
    if (isStill) {
      _flight.value = 1;
    } else {
      _flight.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    _rest?.cancel();
    _idle.dispose();
    super.dispose();
  }

  static const _ends = {
    PenaltyDirection.left: Offset(-122, -168),
    PenaltyDirection.middle: Offset(0, -172),
    PenaltyDirection.right: Offset(122, -168),
  };

  /// In the hands of the keeper.
  static const _holds = {
    PenaltyDirection.left: Offset(-108, -158),
    PenaltyDirection.middle: Offset(0, -196),
    PenaltyDirection.right: Offset(108, -158),
  };

  static double _part(double value, double from, double to, Curve curve) =>
      curve.transform(((value - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    final kick = widget.kick;
    final isOver = kick != null && _flight.isCompleted;
    final talk = widget.talk;
    final role = widget.role;
    final onChosen = kick == null ? widget.onChosen : null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PenaltyScene.maxWidth),
        child: AspectRatio(
          aspectRatio: PenaltyScene.size.aspectRatio,
          child: ClipRect(
            child: FittedBox(
              child: SizedBox.fromSize(
                size: PenaltyScene.size,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        look.penaltyAsset('scene'),
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                        gaplessPlayback: true,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: Listenable.merge([_flight, _idle]),
                      builder: (context, _) => _players(look, kick),
                    ),
                    if (role != null && kick == null)
                      Positioned(
                        left: 14,
                        top: 12,
                        width: 170,
                        child: _Role(role),
                      ),
                    if (talk != null && kick == null)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: PopIn(
                          key: ValueKey(talk),
                          child: Row(
                            spacing: 6,
                            children: [
                              PenaltyFace(profile: widget.opponent, size: 46),
                              SpeechBubble(talk, maxWidth: 150),
                            ],
                          ),
                        ),
                      ),
                    if (onChosen != null)
                      for (final direction in PenaltyDirection.values)
                        Positioned(
                          left: 44 + 102.0 * direction.index,
                          top: 98,
                          width: 98,
                          height: 204,
                          child: _Target(
                            direction: direction,
                            isShot: widget.isMine,
                            onTap: () => onChosen(direction),
                          ),
                        ),
                    if (isOver)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 280,
                        child: _Verdict(isMine: widget.isMine, kick: kick),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _players(AppLook look, PenaltyKick? kick) {
    final keeper = widget.isMine ? widget.opponent : widget.me;
    final shooter = widget.isMine ? widget.me : widget.opponent;
    final time = kick == null ? 0.0 : _flight.value;
    final dive = kick == null
        ? 0.0
        : _part(time, 0.43, 0.86, const Cubic(0.2, 0.8, 0.4, 1));
    final flight = kick == null
        ? 0.0
        : _part(time, 0.43, 0.97, const Cubic(0.2, 0.5, 0.6, 1));
    final idle = Curves.easeInOut.transform(_idle.value);
    final side = kick == null || kick.dive == PenaltyDirection.middle
        ? 0
        : kick.dive == PenaltyDirection.left
        ? -1
        : 1;
    final end = kick == null
        ? Offset.zero
        : (kick.isGoal ? _ends : _holds)[kick.shot]!;
    // Higher than on a straight line in the first part.
    final ball = Offset(
      end.dx * flight,
      end.dy * (flight + 0.24 * flight * (1 - flight)),
    );
    return Stack(
      children: [
        Positioned(
          left: 125,
          top: 100,
          width: 140,
          height: 168,
          child: Transform.translate(
            offset: kick == null
                ? Offset(-5 + 10 * idle, -3 * idle)
                : Offset(26.6 * side * dive, (side == 0 ? -15 : -13) * dive),
            child: Transform.rotate(
              alignment: const Alignment(0, 0.1),
              angle: side * dive * 64 * pi / 180,
              child: PenaltyFigure(
                profile: keeper,
                pose: dive > 0 ? PenaltyPose.up : PenaltyPose.ready,
              ),
            ),
          ),
        ),
        Positioned(
          left: 163,
          top: 352,
          width: 64,
          height: 16,
          child: Opacity(
            opacity: 1 - (flight * 2).clamp(0, 1),
            child: const DecoratedBox(
              decoration: ShapeDecoration(
                shape: OvalBorder(),
                color: SceneInk.shadow,
              ),
            ),
          ),
        ),
        Positioned(
          left: look.playsWithPieces ? 2 : 28,
          top: look.playsWithPieces ? 278 : 268,
          width: 130,
          height: 150,
          child: _foot(look, time, shooter),
        ),
        Positioned(
          left: 165 + ball.dx,
          top: 305 + ball.dy,
          width: 60,
          height: 60,
          child: Transform.rotate(
            angle: flight * 420 * pi / 180,
            child: Transform.scale(
              scale: 1 - 0.38 * flight,
              child: SvgPicture.asset(
                look.ballAsset,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// A leg swings; a round piece takes a run-up and hits the ball.
  Widget _foot(AppLook look, double time, FriendProfile? shooter) {
    final back = _part(time, 0, 0.25, Curves.easeIn);
    final forward = _part(time, 0.25, 0.46, Curves.easeIn);
    final figure = PenaltyFigure(profile: shooter, pose: PenaltyPose.foot);
    if (look.playsWithPieces) {
      return Transform.translate(
        offset: Offset(-10 * back + 82 * forward, 20 * back - 34 * forward),
        child: figure,
      );
    }
    return Transform.rotate(
      alignment: const Alignment(-0.6, 1),
      angle: (-24 - 28 * back + 64 * forward) * pi / 180,
      child: figure,
    );
  }
}

class _Role extends StatelessWidget {
  const _Role(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        // A part of the drawing.
        textScaler: TextScaler.noScaling,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontSize: 28 * skin.style.displayScale,
          height: 1.05,
          color: skin.look == AppLook.comic ? SceneInk.speech : SceneInk.white,
        ),
      ),
    );
  }
}

/// Where the user can shoot or dive.
class _Target extends StatelessWidget {
  const _Target({
    required this.direction,
    required this.isShot,
    required this.onTap,
  });

  final PenaltyDirection direction;
  final bool isShot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final isSquare = style.controlRadius == 0;
    return Semantics(
      button: true,
      label: isShot
          ? loc.penalty_shoot_to(direction.name)
          : loc.penalty_dive_to(direction.name),
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(style.controlRadius),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: SizedBox.square(
                  dimension: 80,
                  // The keeper stands in the middle.
                  child: direction == PenaltyDirection.middle
                      ? null
                      : CustomPaint(painter: _RingPainter(isSquare: isSquare)),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: SceneInk.white,
                  borderRadius: BorderRadius.circular(style.controlRadius),
                  border: style.outlineWidth == 0
                      ? null
                      : Border.all(
                          color: SceneInk.speech,
                          width: style.outlineWidth,
                        ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Text(
                    loc.penalty_direction(direction.name),
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: SceneInk.step,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dashed ring in the corner of the goal.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.isSquare});

  final bool isSquare;

  static const _width = 4.0;
  static const _dash = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_width / 2);
    final path = isSquare ? (Path()..addRect(rect)) : (Path()..addOval(rect));
    canvas.drawPath(
      path,
      Paint()..color = SceneInk.white.withValues(alpha: 0.15),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..color = SceneInk.white;
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash * 1.7) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      isSquare != oldDelegate.isSquare;
}

/// How a kick ended, in the words of the user.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.isMine, required this.kick});

  final bool isMine;
  final PenaltyKick kick;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isGood = isMine == kick.isGoal;
    final text = isMine
        ? (kick.isGoal ? loc.penalty_goal : loc.penalty_saved)
        : (kick.isGoal ? loc.penalty_conceded : loc.penalty_you_saved);
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontSize: 54 * AppSkin.of(context).style.displayScale,
      fontWeight: AppSkin.of(context).style.numberWeight,
      height: 1.1,
      color: isGood ? SceneInk.chosen : SceneInk.white,
    );
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeJoin = StrokeJoin.round
      ..color = SceneInk.step;
    return PopIn(
      child: Transform.rotate(
        angle: -4 * pi / 180,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Stack(
              children: [
                ExcludeSemantics(
                  child: Text(
                    text,
                    textScaler: TextScaler.noScaling,
                    // A paint and a colour exclude each other.
                    style: TextStyle(
                      fontFamily: style?.fontFamily,
                      fontSize: style?.fontSize,
                      fontWeight: style?.fontWeight,
                      height: style?.height,
                      letterSpacing: style?.letterSpacing,
                      foreground: outline,
                    ),
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    text,
                    textScaler: TextScaler.noScaling,
                    style: style,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
