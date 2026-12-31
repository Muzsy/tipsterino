import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../../domain/more_less_game.dart';
import 'more_less_figure.dart';
import 'pile.dart';

/// Two piles and the player between them. While [isRevealing] the second one grows, then
/// [onRevealed] is called.
class MoreLessScene extends StatefulWidget {
  const MoreLessScene({
    super.key,
    required this.me,
    required this.turn,
    required this.question,
    this.choice,
    this.isCaptain = false,
    this.isRevealing = false,
    this.isRight = false,
    this.onGrown,
    this.onRevealed,
  });

  final FriendProfile me;
  final int turn;

  /// Knows the second number only while [isRevealing].
  final MoreLessQuestion question;

  /// What the user said, null before that and when the time ran out.
  final MoreLessChoice? choice;
  final bool isCaptain;
  final bool isRevealing;
  final bool isRight;

  /// When the pile is whole, and when there was time to look at it.
  final VoidCallback? onGrown;
  final VoidCallback? onRevealed;

  static const size = Size(390, 400);
  static const maxWidth = 620.0;

  /// How long the result stays on the screen.
  static const rest = Duration(milliseconds: 2100);

  @override
  State<MoreLessScene> createState() => _MoreLessSceneState();
}

class _MoreLessSceneState extends State<MoreLessScene>
    with TickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _pour = AnimationController(vsync: this);
  late final _doubt = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  PilePour? _plan;
  Timer? _rest;
  bool _isGrown = false;
  bool _hasStarted = false;

  /// What leaves to the left.
  MoreLessItem? _leaving;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    _slideIn(null);
    if (widget.isRevealing) _reveal();
  }

  @override
  void didUpdateWidget(MoreLessScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.turn != widget.turn) {
      _rest?.cancel();
      _isGrown = false;
      _pour.reset();
      final isNext = oldWidget.question.second.id == widget.question.first.id;
      _slideIn(isNext ? oldWidget.question.first : null);
    }
    if (widget.isRevealing &&
        (!oldWidget.isRevealing || oldWidget.turn != widget.turn)) {
      _reveal();
    }
  }

  bool get _isStill => MediaQuery.disableAnimationsOf(context);

  void _slideIn(MoreLessItem? leaving) {
    _leaving = leaving;
    if (_isStill) {
      _slide.value = 1;
    } else {
      _slide.forward(from: 0);
      _doubt.repeat(reverse: true);
    }
  }

  void _reveal() {
    _doubt.stop();
    final MoreLessQuestion(:first, :second) = widget.question;
    final look = AppSkin.of(context).look;
    final plan = _plan = PilePour(look, second.value ?? 0, first.value ?? 0);
    if (_isStill) {
      _pour.value = 1;
      // Not while the page is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isGrown) _onGrown();
      });
    } else {
      _pour
        ..duration = plan.duration
        ..forward(from: 0).then((_) {
          if (mounted && !_isGrown) _onGrown();
        });
    }
  }

  void _onGrown() {
    setState(() => _isGrown = true);
    widget.onGrown?.call();
    _rest = Timer(MoreLessScene.rest, () => widget.onRevealed?.call());
  }

  @override
  void dispose() {
    _slide.dispose();
    _pour.dispose();
    _doubt.dispose();
    _rest?.cancel();
    super.dispose();
  }

  static const _left = 27.0;
  static const _right = 233.0;

  @override
  Widget build(BuildContext context) {
    final AppSkin(:look, :style) = AppSkin.of(context);
    final MoreLessQuestion(:round, :first, :second) = widget.question;
    final known = first.value ?? 0;
    // Until the answer the size of the pieces depends only on what can be seen.
    final layout = PileLayout(
      look,
      round.topic,
      widget.isRevealing
          ? max((known * 1.5).ceil(), second.value ?? 0)
          : max((known * 1.5).ceil(), 12),
    );
    final leaving = _leaving;
    final mark = _markTop + layout.topOf(known);
    final choice = widget.choice;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MoreLessScene.maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            width: constraints.maxWidth,
            height: min(
              constraints.maxWidth / MoreLessScene.size.aspectRatio,
              constraints.maxHeight,
            ),
            child: ClipRect(
              child: Stack(
                children: [
                  // To both edges, also when the piles are narrower.
                  Positioned.fill(
                    child: Image.asset(
                      look.moreLessAsset('scene.webp'),
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                      gaplessPlayback: true,
                    ),
                  ),
                  Positioned.fill(
                    child: FittedBox(
                      child: SizedBox.fromSize(
                        size: MoreLessScene.size,
                        child: AnimatedBuilder(
                          animation: _slide,
                          builder: (context, _) {
                            final t = look == AppLook.arcade
                                ? (_slide.value * 7).floor() / 7
                                : Curves.easeOutCubic.transform(_slide.value);
                            final isNext = leaving != null;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                if (isNext && t < 1)
                                  _column(
                                    _left - 206 * t,
                                    leaving,
                                    round.topic,
                                    layout,
                                  ),
                                _column(
                                  isNext
                                      ? _right - (_right - _left) * t
                                      : _left,
                                  first,
                                  round.topic,
                                  layout,
                                ),
                                _column(
                                  _right + 190 * (1 - t),
                                  second,
                                  round.topic,
                                  layout,
                                  isSecond: true,
                                ),
                                if (_slide.isCompleted)
                                  Positioned(
                                    left: 22,
                                    right: 22,
                                    top: mark - 3,
                                    height: 6,
                                    child: _Mark(isThin: look == AppLook.calm),
                                  ),
                                Positioned(
                                  left: 150,
                                  top: 224,
                                  width: 90,
                                  height: 113,
                                  child: MoreLessFigure(
                                    profile: widget.me,
                                    pose: _isGrown
                                        ? widget.isRight
                                              ? MoreLessPose.win
                                              : MoreLessPose.lose
                                        : choice != null || widget.isRevealing
                                        ? MoreLessPose.think
                                        : MoreLessPose.idle,
                                    isCaptain: widget.isCaptain,
                                  ),
                                ),
                                if (choice != null)
                                  Positioned(
                                    left: 163,
                                    top: 112,
                                    width: 64,
                                    height: 64,
                                    child: PopIn(
                                      key: ValueKey(widget.turn),
                                      child: ChoiceArrow(
                                        choice,
                                        color: SceneInk.chosen,
                                        hasOutline: true,
                                      ),
                                    ),
                                  ),
                                if (_isGrown)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    top: 344,
                                    height: 54,
                                    child: _Verdict(
                                      choice: choice,
                                      isRight: widget.isRight,
                                      isCaptain: widget.isCaptain,
                                      hasAnswered: choice != null,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _markTop = 112.0;

  Widget _column(
    double left,
    MoreLessItem item,
    MoreLessTopic topic,
    PileLayout layout, {
    bool isSecond = false,
  }) {
    final isHidden = isSecond && !widget.isRevealing;
    return Positioned(
      key: ValueKey(item.id),
      left: left,
      top: 0,
      width: 130,
      height: 350,
      child: PileColumn(
        item: item,
        topic: topic,
        layout: layout,
        isHidden: isHidden,
        pour: isSecond && widget.isRevealing ? _plan : null,
        time: isSecond && widget.isRevealing ? _pour : null,
        doubt: isHidden ? _doubt : null,
      ),
    );
  }
}

/// The sign of a club or a player, the pile below it and its number.
class PileColumn extends ConsumerWidget {
  const PileColumn({
    super.key,
    required this.item,
    required this.topic,
    required this.layout,
    this.isHidden = false,
    this.pour,
    this.time,
    this.doubt,
    this.hasNumber = true,
  });

  final MoreLessItem item;
  final MoreLessTopic topic;
  final PileLayout layout;
  final bool isHidden;
  final PilePour? pour;
  final Animation<double>? time;

  /// Moves the question mark.
  final Animation<double>? doubt;

  /// Not on the poster.
  final bool hasNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final AppSkin(:look, :style) = AppSkin.of(context);
    final club = item.club.isEmpty ? item.name : item.club;
    final pieces =
        ref
            .watch(pilePiecesProvider(pileKind(look, topic, club)))
            .valueOrNull ??
        const [];
    final value = item.value ?? 0;
    final colors = ClubColorMapper.visible(TeamColors.of(club));
    final isComic = look == AppLook.comic;
    final nameStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontSize: 20 * style.displayScale,
      height: 1.1,
      color: isComic ? SceneInk.speech : SceneInk.white,
    );
    Widget cage(String file) => Positioned(
      left: -6,
      top: 96,
      width: 142,
      height: 220,
      child: SvgPicture(
        SvgAssetLoader(look.moreLessAsset(file), colorMapper: colors),
        excludeFromSemantics: true,
      ),
    );
    return Semantics(
      container: true,
      label: isHidden
          ? loc.more_less_pile_hidden(item.name)
          : loc.more_less_pile(item.name, value),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          cage('back.svg'),
          Positioned(
            left: 10,
            top: 112,
            child: RepaintBoundary(
              child: CustomPaint(
                size: PileLayout.size,
                painter: isHidden
                    ? null
                    : PilePainter(
                        layout: layout,
                        pieces: pieces,
                        count: value,
                        pour: pour,
                        time: time,
                      ),
              ),
            ),
          ),
          cage('front.svg'),
          Positioned(
            left: -24,
            right: -24,
            top: 9,
            height: 82,
            child: Column(
              mainAxisAlignment: hasNumber
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.end,
              children: [
                TeamPicture(club, height: hasNumber ? 56 : 66),
                if (hasNumber)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DecoratedBox(
                      decoration: isComic
                          ? BoxDecoration(
                              color: SceneInk.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(width: 2.5),
                            )
                          : const BoxDecoration(),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isComic ? 7 : 0,
                        ),
                        child: Text(
                          item.name,
                          maxLines: 1,
                          textScaler: TextScaler.noScaling,
                          style: nameStyle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (isHidden) _question(context, style, look),
          if (hasNumber)
            Positioned(
              left: 0,
              right: 0,
              top: 308,
              child: Center(child: _number(context, style, value)),
            ),
        ],
      ),
    );
  }

  Widget _question(BuildContext context, LookStyle style, AppLook look) {
    final text = OutlinedText(
      '?',
      style: Theme.of(context).textTheme.headlineSmall!.copyWith(
        fontSize: 112 * style.displayScale,
        height: 1,
        color: look == AppLook.calm ? style.pileSign.text : SceneInk.chosen,
      ),
      outline: look == AppLook.calm ? 0 : 10,
    );
    final doubt = this.doubt;
    return Positioned(
      left: 0,
      right: 0,
      top: 146,
      child: Center(
        child: doubt == null
            ? text
            : AnimatedBuilder(
                animation: doubt,
                child: text,
                builder: (context, child) {
                  final t = Curves.easeInOut.transform(doubt.value);
                  return Transform.rotate(
                    angle: (14 * t - 7) * pi / 180,
                    child: Transform.scale(scale: 1 + 0.08 * t, child: child),
                  );
                },
              ),
      ),
    );
  }

  Widget _number(BuildContext context, LookStyle style, int value) {
    Widget sign(String text) => Container(
      constraints: const BoxConstraints(minWidth: 78),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: style.pileSign.ground,
        borderRadius: BorderRadius.circular(style.controlRadius.clamp(0, 21)),
        border: Border.all(color: style.pileSign.text, width: 3),
      ),
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontSize: 32 * style.displayScale,
          fontWeight: style.numberWeight,
          height: 1,
          color: style.pileSign.text,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
    final (pour, time) = (this.pour, this.time);
    if (isHidden) return IntrinsicWidth(child: sign('?'));
    if (pour == null || time == null) {
      return IntrinsicWidth(child: sign('$value'));
    }
    return AnimatedBuilder(
      animation: time,
      builder: (context, _) => IntrinsicWidth(
        child: sign(
          '${time.isCompleted ? value : pour.landedAt(time.value * pour.duration.inMilliseconds)}',
        ),
      ),
    );
  }
}

/// A letter or a word of a drawing with a dark line around it.
class OutlinedText extends StatelessWidget {
  const OutlinedText(
    this.text, {
    super.key,
    required this.style,
    this.outline = 8,
    this.maxLines = 1,
  });

  final String text;
  final TextStyle style;
  final int maxLines;

  /// 0 for none.
  final double outline;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (outline > 0)
        ExcludeSemantics(
          child: Text(
            text,
            maxLines: maxLines,
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling,
            // A paint and a colour exclude each other.
            style: TextStyle(
              fontFamily: style.fontFamily,
              fontSize: style.fontSize,
              fontWeight: style.fontWeight,
              height: style.height,
              letterSpacing: style.letterSpacing,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = outline
                ..strokeJoin = StrokeJoin.round
                ..color = SceneInk.step,
            ),
          ),
        ),
      Text(
        text,
        maxLines: maxLines,
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        style: style,
      ),
    ],
  );
}

class _Verdict extends StatelessWidget {
  const _Verdict({
    required this.choice,
    required this.isRight,
    required this.isCaptain,
    required this.hasAnswered,
  });

  final MoreLessChoice? choice;
  final bool isRight;
  final bool isCaptain;
  final bool hasAnswered;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    return PopIn(
      child: Transform.rotate(
        angle: -2 * pi / 180,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            liveRegion: true,
            child: OutlinedText(
              !hasAnswered
                  ? loc.more_less_too_late
                  : !isRight
                  ? loc.more_less_wrong
                  : isCaptain
                  ? loc.more_less_right_captain
                  : loc.more_less_right,
              style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                fontSize: 42 * style.displayScale,
                fontWeight: style.numberWeight,
                height: 1.1,
                color: isRight ? SceneInk.chosen : SceneInk.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// From the top of the first pile to the second one.
class _Mark extends StatelessWidget {
  const _Mark({required this.isThin});

  final bool isThin;

  @override
  Widget build(BuildContext context) {
    final painter = CustomPaint(painter: _MarkPainter(isThin: isThin));
    if (MediaQuery.disableAnimationsOf(context)) return painter;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      builder: (context, width, child) => ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: width,
          child: child,
        ),
      ),
      child: SizedBox(width: 346, child: painter),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.isThin});

  final bool isThin;

  @override
  void paint(Canvas canvas, Size size) {
    final width = isThin ? 2.0 : 4.0;
    final colors = [
      (SceneInk.shadow, 1.5),
      (isThin ? SceneInk.white : SceneInk.chosen, 0.0),
    ];
    for (final (color, down) in colors) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = width;
      final y = size.height / 2 + down;
      for (var x = 0.0; x < size.width; x += 14) {
        canvas.drawLine(Offset(x, y), Offset(min(x + 8, size.width), y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => isThin != oldDelegate.isThin;
}

/// The sign of an answer.
class ChoiceArrow extends StatelessWidget {
  const ChoiceArrow(
    this.choice, {
    super.key,
    required this.color,
    this.hasOutline = false,
  });

  final MoreLessChoice choice;
  final Color color;
  final bool hasOutline;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ArrowPainter(
      isUp: choice == MoreLessChoice.more,
      color: color,
      hasOutline: hasOutline,
      isRound: AppSkin.of(context).look != AppLook.arcade,
    ),
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({
    required this.isUp,
    required this.color,
    required this.hasOutline,
    required this.isRound,
  });

  final bool isUp;
  final Color color;
  final bool hasOutline;
  final bool isRound;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 80, size.height / 80);
    if (!isUp) {
      canvas
        ..translate(0, 80)
        ..scale(1, -1);
    }
    final path = Path()
      ..moveTo(40, 6)
      ..lineTo(74, 42)
      ..lineTo(56, 42)
      ..lineTo(56, 74)
      ..lineTo(24, 74)
      ..lineTo(24, 42)
      ..lineTo(6, 42)
      ..close();
    if (hasOutline) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeJoin = isRound ? StrokeJoin.round : StrokeJoin.miter
          ..color = SceneInk.step,
      );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) =>
      isUp != oldDelegate.isUp ||
      color != oldDelegate.color ||
      hasOutline != oldDelegate.hasOutline ||
      isRound != oldDelegate.isRound;
}
