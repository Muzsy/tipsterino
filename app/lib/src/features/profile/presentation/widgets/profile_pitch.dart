import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/tasks/domain/task_board.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/room_style.dart';

import '../level_reward_labels.dart';
import 'pitch_track.dart';

/// The bottom of the profile card, where the avatar and the shirt stand. On the
/// own card a ball rolls to the goal as the XP comes, and a new level is a goal.
class ProfilePitch extends StatefulWidget {
  /// [board] is null until the XP is known.
  const ProfilePitch({super.key, required this.board, this.onTap})
    : isOwn = true;

  /// Only the ground, as the XP of others is not shown.
  const ProfilePitch.ofOther({super.key})
    : isOwn = false,
      board = null,
      onTap = null;

  final TaskBoard? board;
  final VoidCallback? onTap;
  final bool isOwn;

  /// How far the feet of those who stand on it are below its top.
  static const standing = _edge + 13;

  /// Grass, boards or a line that stand out over the ground.
  static const _edge = 12.0;
  static const _trackHeight = 26.0;
  static const _textSize = 14.0;

  static double heightOf(BuildContext context, {required bool isOwn}) =>
      _edge +
      (isOwn
          ? 9 + _trackHeight + MediaQuery.textScalerOf(context).scale(20) + 7
          : 26);

  @override
  State<ProfilePitch> createState() => _ProfilePitchState();
}

class _ProfilePitchState extends State<ProfilePitch>
    with TickerProviderStateMixin {
  static const _ball = ProfilePitch._trackHeight;
  static const _goal = 58.0;

  /// Around the goal in its image: 3 of 60.
  static const _goalMargin = _goal / 20;
  static const _imageScale = 3.0;
  static const _side = 14.0;

  /// Past 1, which is in front of the goal, the ball is in the net.
  static const _inNet = 2.0;

  late final AnimationController _roll;

  /// The net moves and the new level is told.
  late final AnimationController _cheer;

  /// Where it stops, upright.
  double _end = 0;

  /// What the ball shows, or is on its way to show.
  TaskBoard? _shown;

  /// The level of the goal that is being scored.
  int? _scored;

  @override
  void initState() {
    super.initState();
    _roll = AnimationController.unbounded(vsync: this);
    _cheer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(ProfilePitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  /// Not while the page is behind another one, so that no goal is missed.
  void _follow() {
    final board = widget.board;
    final shown = _shown;
    if (board == null || !TickerMode.valuesOf(context).enabled) return;
    if (shown?.xp == board.xp && shown?.nextLevelXp == board.nextLevelXp) {
      return;
    }
    _shown = board;
    // The ball goes there after the goal.
    if (_scored != null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _roll.value = _end = board.levelProgress;
    } else if (shown != null && board.level > shown.level) {
      _scored = board.level;
      _rollTo(_inNet).then((_) => _cheer.forward(from: 0)).then((_) {
        if (!mounted) return;
        setState(() => _scored = null);
        _roll.value = 0;
        _rollTo(_shown!.levelProgress);
      });
    } else {
      _rollTo(board.levelProgress);
    }
  }

  TickerFuture _rollTo(double end) {
    _end = end;
    return _roll.animateTo(
      end,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _roll.dispose();
    _cheer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    final ground = Image.asset(
      look.pitchAsset,
      scale: _imageScale,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.none,
      alignment: Alignment.topLeft,
      repeat: ImageRepeat.repeatX,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
    final height = ProfilePitch.heightOf(context, isOwn: widget.isOwn);
    if (!widget.isOwn) return SizedBox(height: height, child: ground);
    final board = _shown;
    final scored = _scored;
    final loc = AppLocalizations.of(context)!;
    final text = board == null
        ? null
        : scored != null
        ? loc.levelReached(scored)
        : loc.xpToLevel(board.nextLevelXp - board.xp, board.level + 1);
    return Semantics(
      button: widget.onTap != null,
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ground),
              Positioned(
                left: _side,
                right: _side + _goal + 8,
                top: ProfilePitch._edge + 9,
                height: _ball,
                child: _track(look),
              ),
              Positioned(
                right: 12 - _goalMargin,
                bottom: 12 - _goalMargin,
                child: AnimatedBuilder(
                  animation: _cheer,
                  builder: (context, goal) => Transform.scale(
                    scaleX: 1 + _shake(_cheer.value),
                    alignment: Alignment.bottomCenter,
                    child: goal,
                  ),
                  child: Image.asset(
                    look.goalAsset,
                    width: _goal + 2 * _goalMargin,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                  ),
                ),
              ),
              if (text != null)
                Positioned(
                  left: _side + 1,
                  right: _side + _goal + 4,
                  bottom: 6,
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      // The pitch is dark in every look.
                      color: look == AppLook.arcade
                          ? const Color(0xFF5CF2A0)
                          : const Color(0xFFFFFFFF),
                      fontSize: ProfilePitch._textSize,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (scored != null)
                Positioned(
                  right: _side + _goal + 6,
                  top: ProfilePitch._edge,
                  child: ScaleTransition(
                    scale: CurvedAnimation(
                      parent: _cheer,
                      curve: const Interval(0, 0.2, curve: Curves.easeOutBack),
                    ),
                    child: _GoalSign(loc.profile_goal(scored)),
                  ),
                ),
              Positioned.fill(child: InkWell(onTap: widget.onTap)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _track(AppLook look) => RepaintBoundary(
    child: LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: _roll,
        builder: (context, ball) {
          final way = constraints.maxWidth - _ball;
          final at = _roll.value;
          final deep = max(0.0, at - 1);
          final left = way * min(at, 1) + (_ball + 24) * deep;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: PitchTrackPainter(
                    look,
                    ball: at == 0 ? 0 : left + _ball / 2,
                  ),
                ),
              ),
              Positioned(
                left: left,
                top: 3 * deep,
                child: Transform.rotate(
                  angle: (at - _end) * way / (_ball / 2),
                  child: ball,
                ),
              ),
            ],
          );
        },
        child: SvgPicture.asset(
          look.ballAsset,
          width: _ball,
          height: _ball,
          excludeFromSemantics: true,
        ),
      ),
    ),
  );

  /// Of the net, dying away in the first third.
  static double _shake(double time) =>
      time >= 0.35 ? 0 : 0.14 * sin(time / 0.35 * 3 * pi) * (1 - time / 0.35);
}

/// Tells the goal, on the kind of sign that the look has.
class _GoalSign extends StatelessWidget {
  const _GoalSign(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final room = RoomStyle.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: room.sign,
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(color: room.onSign),
      ),
    );
  }
}
