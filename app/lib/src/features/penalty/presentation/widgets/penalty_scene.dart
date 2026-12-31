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

  /// How long a kick is on screen: the run-up, the ball in the air and what comes of
  /// it, then the result stays.
  static const _flight = Duration(milliseconds: 1250);
  static const _result = Duration(milliseconds: 750);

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

  /// The moments of a kick, as parts of its time.
  static const _hit = 0.24;
  static const _arrival = 0.56;
  static const _verdict = 0.62;

  /// Where the ball lies, and where it hits the net.
  static const _spot = Offset(195, 335);
  static const _ends = {
    PenaltyDirection.left: Offset(84, 138),
    PenaltyDirection.middle: Offset(195, 130),
    PenaltyDirection.right: Offset(306, 138),
  };

  static double _part(double value, double from, double to, Curve curve) =>
      curve.transform(((value - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    final kick = widget.kick;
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
                    if (kick != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 280,
                        child: AnimatedBuilder(
                          animation: _flight,
                          builder: (context, verdict) =>
                              _flight.value < _verdict
                              ? const SizedBox.shrink()
                              : verdict!,
                          child: _Verdict(isMine: widget.isMine, kick: kick),
                        ),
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

  /// The keeper at a moment of the kick. [gloves] is where the ball stays when it is
  /// saved.
  ({
    Offset center,
    double angle,
    PenaltyPose pose,
    double squash,
    Offset gloves,
  })
  _keeper(PenaltyDirection? dive, double time) {
    const stand = Offset(195, 184);
    if (dive == null) {
      final idle = Curves.easeInOut.transform(_idle.value);
      return (
        center: stand + Offset(-7 + 14 * idle, 0),
        angle: 0,
        pose: PenaltyPose.ready,
        squash: 0.03 * (1 - (2 * idle - 1).abs()),
        gloves: stand,
      );
    }
    // Goes down a little, then jumps just after the shot.
    final crouch = _part(time, 0.1, 0.28, Curves.easeOut);
    final jump = _part(time, 0.28, _arrival, Curves.easeOutCubic);
    final fall = _part(time, _arrival, 0.84, Curves.easeInQuad);
    if (jump == 0) {
      return (
        center: stand,
        angle: 0,
        pose: PenaltyPose.ready,
        squash: 0.1 * crouch,
        gloves: stand,
      );
    }
    if (dive == PenaltyDirection.middle) {
      final center = stand + Offset(0, -22 * jump + 20 * fall);
      return (
        center: center,
        angle: 0,
        pose: PenaltyPose.up,
        squash: 0.1 * (1 - jump),
        gloves: center + const Offset(0, -66),
      );
    }
    final side = dive == PenaltyDirection.left ? -1.0 : 1.0;
    // All of him has to leave the middle, or a shot there would go through him.
    final center = stand + Offset(side * 90 * jump, -30 * jump + 58 * fall);
    final angle = side * (-46 * (1 - jump) - 10 * fall) * pi / 180;
    final reach = Offset(side * 51, -20);
    return (
      center: center,
      angle: angle,
      pose: PenaltyPose.dive,
      squash: 0,
      gloves:
          center +
          Offset(
            reach.dx * cos(angle) - reach.dy * sin(angle),
            reach.dx * sin(angle) + reach.dy * cos(angle),
          ),
    );
  }

  /// The ball flies in an arc, then stays with the keeper or drops from the net.
  Offset _ballAt(PenaltyKick kick, double time) {
    final flight = _part(time, _hit, _arrival, Curves.easeOut);
    final end = kick.isGoal
        ? _ends[kick.shot]!
        : _keeper(kick.dive, max(time, _arrival)).gloves;
    final ball =
        Offset.lerp(_spot, end, flight)! +
        Offset(0, -46 * 4 * flight * (1 - flight) * 0.5);
    if (!kick.isGoal || time <= _arrival) return ball;
    final drop = _part(time, _arrival + 0.06, 1, Curves.bounceOut);
    return Offset(ball.dx, ball.dy + (232 - ball.dy) * drop);
  }

  Widget _players(AppLook look, PenaltyKick? kick) {
    final keeper = widget.isMine ? widget.opponent : widget.me;
    final shooter = widget.isMine ? widget.me : widget.opponent;
    final time = kick == null ? 0.0 : _flight.value;
    final player = _keeper(kick?.dive, time);
    final size = player.pose.size;
    // As large on the pitch as he stands there.
    final scale = player.pose == PenaltyPose.dive ? 0.9 : 1.13;
    final flight = _part(time, _hit, _arrival, Curves.easeOut);
    final ball = kick == null ? _spot : _ballAt(kick, time);
    final ballSize = 60 * (1 - 0.42 * flight);
    final height = (player.center.dy - 184).clamp(-30.0, 0.0) / -30;
    final isBehind = kick != null && kick.isGoal && time > _hit + 0.16;
    final ballPicture = Positioned.fromRect(
      rect: Rect.fromCenter(center: ball, width: ballSize, height: ballSize),
      child: Transform.rotate(
        angle: _part(time, _hit, 1, Curves.easeOut) * 560 * pi / 180,
        child: SvgPicture.asset(look.ballAsset, excludeFromSemantics: true),
      ),
    );
    return Stack(
      children: [
        if (kick != null)
          Positioned.fill(
            child: CustomPaint(
              painter: _KickPainter(
                trail: [
                  if (flight > 0 && time < _arrival + 0.08)
                    for (var i = 1; i <= 5; i++)
                      if (time - i * 0.025 > _hit)
                        _ballAt(kick, min(time, _arrival) - i * 0.025),
                ],
                end: _ballAt(kick, _arrival),
                impact: _part(time, _arrival, 0.92, Curves.easeOut),
                isGoal: kick.isGoal,
              ),
            ),
          ),
        Positioned.fromRect(
          rect: Rect.fromCenter(
            center: Offset(player.center.dx, 264),
            width: (player.pose == PenaltyPose.dive ? 120 : 92) - 24 * height,
            height: 13,
          ),
          child: const _Shadow(),
        ),
        // In the net it is behind the keeper.
        if (isBehind) ballPicture,
        Positioned.fromRect(
          rect: Rect.fromCenter(
            center: player.center,
            width: size.width * scale,
            height: size.height * scale,
          ),
          child: Transform.rotate(
            angle: player.angle,
            child: Transform.scale(
              alignment: Alignment.bottomCenter,
              scaleX: 1 + player.squash * 0.5,
              scaleY: 1 - player.squash,
              child: PenaltyFigure(
                profile: keeper,
                pose: player.pose,
                isMirrored:
                    player.pose == PenaltyPose.dive &&
                    kick?.dive == PenaltyDirection.right,
              ),
            ),
          ),
        ),
        Positioned(
          left: 163 + (ball.dx - _spot.dx) * 0.6,
          top: 352 - 60 * flight,
          width: 64,
          height: 16,
          child: Opacity(
            opacity: 1 - (flight * 1.6).clamp(0, 1),
            child: const _Shadow(),
          ),
        ),
        Positioned(
          left: look.playsWithPieces ? 2 : 28,
          top: look.playsWithPieces ? 278 : 268,
          width: 130,
          height: 150,
          child: _foot(look, time, shooter),
        ),
        if (!isBehind) ballPicture,
      ],
    );
  }

  /// A leg swings; a round piece takes a run-up and hits the ball.
  Widget _foot(AppLook look, double time, FriendProfile? shooter) {
    final back = _part(time, 0, 0.14, Curves.easeOut);
    final forward = _part(time, 0.14, 0.27, Curves.easeIn);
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

class _Shadow extends StatelessWidget {
  const _Shadow();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: ShapeDecoration(shape: OvalBorder(), color: SceneInk.shadow),
  );
}

/// The trail of the ball, and what it does where it arrives: the net bulges, or it
/// bangs on the gloves.
class _KickPainter extends CustomPainter {
  const _KickPainter({
    required this.trail,
    required this.end,
    required this.impact,
    required this.isGoal,
  });

  /// The nearest one first.
  final List<Offset> trail;
  final Offset end;

  /// From 0 to 1, how far it is over.
  final double impact;
  final bool isGoal;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (index, point) in trail.indexed) {
      canvas.drawCircle(
        point,
        17.0 - 2.6 * index,
        Paint()..color = SceneInk.white.withValues(alpha: 0.34 - 0.06 * index),
      );
    }
    if (impact == 0 || impact == 1) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * (1 - impact) + 0.5
      ..strokeCap = StrokeCap.round
      ..color = SceneInk.white.withValues(alpha: 1 - impact);
    if (isGoal) {
      canvas
        ..save()
        ..clipRect(const Rect.fromLTRB(50, 100, 340, 244));
      for (var ring = 1; ring <= 3; ring++) {
        canvas.drawCircle(end, 22.0 * ring * (0.4 + impact), paint);
      }
      canvas.restore();
      return;
    }
    for (var i = 0; i < 10; i++) {
      final way = Offset.fromDirection(i * pi / 5 + 0.3);
      canvas.drawLine(
        end + way * (24 + 14 * impact),
        end + way * (32 + 30 * impact),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_KickPainter oldDelegate) =>
      impact != oldDelegate.impact ||
      trail.length != oldDelegate.trail.length ||
      trail.firstOrNull != oldDelegate.trail.firstOrNull;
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
