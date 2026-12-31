import 'dart:math';

import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_figure.dart';
import 'package:tipsterino/src/features/more_less/presentation/widgets/more_less_scene.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';

import '../../domain/card_battle.dart';
import 'card_paper.dart';
import 'club_card_view.dart';
import 'topic_icon.dart';

/// How far a round is on the table.
enum CardStage {
  /// Somebody still has to lay a card.
  open,

  /// Both cards are there, one of them face down.
  laid,

  /// Both can be seen.
  up,

  /// The stronger one strikes the other.
  result,
}

/// The table: both players behind their cards, and between them what counts.
class CardBattleScene extends StatefulWidget {
  const CardBattleScene({
    super.key,
    required this.me,
    required this.opponent,
    required this.isPrevious,
    required this.stage,
    required this.sign,
    required this.value,
    this.topic,
    this.myCard,
    this.otherCard,
    this.hasOtherCard = false,
    this.isMyTurn = false,
    this.winner,
    this.verdict,
    this.hasToken = true,
  });

  final FriendProfile me;

  /// Null for the machine.
  final FriendProfile? opponent;
  final bool isPrevious;
  final CardStage stage;

  /// Below the topic: its name, or who is next.
  final String sign;

  /// What the round is worth.
  final int value;
  final CardTopic? topic;
  final ClubCard? myCard;

  /// Known from [CardStage.up].
  final ClubCard? otherCard;

  /// Whether there is a card of the other one, face down.
  final bool hasOtherCard;
  final bool isMyTurn;
  final CardRoundWinner? winner;

  /// Over the cards at the end of the round.
  final String? verdict;
  final bool hasToken;

  static const size = Size(460, 290);
  static const maxWidth = 540.0;

  static const _slide = Duration(milliseconds: 380);
  static const _flip = Duration(milliseconds: 450);

  @override
  State<CardBattleScene> createState() => _CardBattleSceneState();
}

class _CardBattleSceneState extends State<CardBattleScene>
    with SingleTickerProviderStateMixin {
  /// The strike, the burst and the flight of the points.
  late final _strike = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  /// A card that has been laid does not slide in again when it wins or loses.
  final _myKey = GlobalKey();
  final _otherKey = GlobalKey();

  bool get _isStill => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.stage == CardStage.result && _strike.isDismissed) _start();
  }

  @override
  void didUpdateWidget(CardBattleScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage == widget.stage) return;
    if (widget.stage == CardStage.result) {
      _start();
    } else {
      _strike.reset();
    }
  }

  void _start() => _isStill ? _strike.value = 1 : _strike.forward(from: 0);

  @override
  void dispose() {
    _strike.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    final isMine = widget.winner == CardRoundWinner.me;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: CardBattleScene.maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            width: constraints.maxWidth,
            height: min(
              constraints.maxWidth / CardBattleScene.size.aspectRatio,
              constraints.maxHeight,
            ),
            child: ClipRect(
              child: Stack(
                children: [
                  // To both edges, also when the table is narrower.
                  Positioned.fill(
                    child: Image.asset(
                      look.moreLessAsset('scene.webp'),
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                      gaplessPlayback: true,
                    ),
                  ),
                  Positioned.fill(
                    child: FittedBox(
                      child: SizedBox.fromSize(
                        size: CardBattleScene.size,
                        child: AnimatedBuilder(
                          animation: _strike,
                          builder: (context, _) => Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // The one who strikes is in front.
                              if (isMine) ...[
                                _side(look, isMe: false),
                                _side(look, isMe: true),
                              ] else ...[
                                _side(look, isMe: true),
                                _side(look, isMe: false),
                              ],
                              _medal(look),
                              if (widget.hasToken) _token(look),
                              if (widget.winner != null) _burst(look),
                              if (widget.stage == CardStage.result)
                                _verdict(context),
                            ],
                          ),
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

  /// A part of the strike, in milliseconds.
  double _at(int from, int to) =>
      ((_strike.value * 1500 - from) / (to - from)).clamp(0, 1);

  Widget _side(AppLook look, {required bool isMe}) {
    final isResult = widget.stage == CardStage.result;
    final winner = widget.winner;
    final hasWon = isResult && winner != null && isMe == (winner.name == 'me');
    final hasLost = isResult && winner != null && !hasWon;
    final profile = isMe ? widget.me : widget.opponent;
    final hasCard = isMe ? widget.myCard != null : widget.hasOtherCard;
    final isThinking =
        widget.stage == CardStage.open &&
        !hasCard &&
        (isMe ? widget.isMyTurn : !widget.isMyTurn);
    final card = Stack(
      clipBehavior: Clip.none,
      children: [
        KeyedSubtree(
          key: isMe ? _myKey : _otherKey,
          child: _card(isMe: isMe),
        ),
        if (hasCard && !look.playsWithPieces && !hasLost)
          ..._hands(look, profile),
      ],
    );
    return Positioned(
      key: ValueKey(isMe),
      left: isMe ? 14 : null,
      right: isMe ? null : 14,
      top: 80,
      width: ClubCardView.size.width,
      height: ClubCardView.size.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: look.playsWithPieces ? 33 : 16,
            top: look.playsWithPieces ? -84 : -78,
            width: look.playsWithPieces ? 84 : 118,
            height: look.playsWithPieces ? 105 : 147,
            child: MoreLessFigure(
              profile: profile,
              pose: hasWon
                  ? MoreLessPose.win
                  : hasLost
                  ? MoreLessPose.lose
                  : isThinking
                  ? MoreLessPose.think
                  : MoreLessPose.idle,
            ),
          ),
          Positioned.fill(
            child: hasWon
                ? Transform(
                    alignment: Alignment.center,
                    transform: _winnerPose(isMe ? 1 : -1),
                    child: card,
                  )
                : hasLost
                ? _loser(look, isMe ? 1 : -1, card)
                : card,
          ),
        ],
      ),
    );
  }

  Widget _card({required bool isMe}) {
    final loc = AppLocalizations.of(context)!;
    if (isMe) {
      final card = widget.myCard;
      if (card == null) {
        return CardSlot(text: widget.isMyTurn ? loc.card_battle_slot : null);
      }
      return _SlideIn(
        key: ValueKey(card.number),
        direction: -1,
        child: ClubCardView(
          card: card,
          isPrevious: widget.isPrevious,
          topic: widget.topic,
        ),
      );
    }
    if (!widget.hasOtherCard) return const CardSlot();
    final card = widget.otherCard;
    final isUp = widget.stage.index >= CardStage.up.index && card != null;
    return _SlideIn(
      key: const ValueKey('other'),
      direction: 1,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isUp ? 1 : 0),
        duration: _isStill ? Duration.zero : CardBattleScene._flip,
        builder: (context, t, _) {
          final isFront = t >= 0.45 && card != null;
          final width = isFront
              ? Curves.easeOutBack.transform(((t - 0.45) / 0.55).clamp(0, 1))
              : 1 - Curves.easeIn.transform((t / 0.45).clamp(0, 1));
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(0, -16 * sin(pi * t), 0, 1)
              ..scaleByDouble(width, 1 + 0.06 * sin(pi * t), 1, 1),
            child: isFront
                ? ClubCardView(
                    card: card,
                    isPrevious: widget.isPrevious,
                    topic: widget.topic,
                  )
                : const CardBack(),
          );
        },
      ),
    );
  }

  /// They hold the card from behind.
  static List<Widget> _hands(AppLook look, FriendProfile? profile) {
    final color = profile == null
        ? switch (look) {
            AppLook.stands => const Color(0xFF17606F),
            AppLook.comic => const Color(0xFF6A2BC2),
            AppLook.arcade => const Color(0xFFFF7AC0),
            _ => const Color(0xFF1F3FD1),
          }
        : look == AppLook.stickers || look == AppLook.arcade
        ? SceneInk.white
        : const Color(0xFFF3C9A0);
    final ink = CardPaper.of(look).ink;
    return [
      for (final isLeft in [true, false])
        Positioned(
          left: isLeft ? 30 : null,
          right: isLeft ? null : 30,
          top: -9,
          width: 17,
          height: 23,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(
                look == AppLook.arcade ? 0 : 9,
              ),
              border: look == AppLook.arcade
                  ? null
                  : Border.all(
                      color: ink,
                      width: look == AppLook.comic ? 3 : 2,
                    ),
            ),
          ),
        ),
    ];
  }

  /// Takes a swing, strikes, and stays a little larger.
  Matrix4 _winnerPose(int direction) {
    final t = _at(0, 600);
    final (dx, angle, scale) = t < 0.35
        ? (-16 * t / 0.35, -9 * t / 0.35, 1.0)
        : t < 0.58
        ? _between((t - 0.35) / 0.23, (-16.0, -9.0, 1.0), (58.0, 11.0, 1.08))
        : _between((t - 0.58) / 0.42, (58.0, 11.0, 1.08), (0.0, 0.0, 1.05));
    return Matrix4.identity()
      ..translateByDouble(dx * direction, 0, 0, 1)
      ..rotateZ(angle * direction * pi / 180)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  static (double, double, double) _between(
    double t,
    (double, double, double) a,
    (double, double, double) b,
  ) {
    final eased = Curves.easeInOut.transform(t.clamp(0, 1));
    double mix(double from, double to) => from + (to - from) * eased;
    return (mix(a.$1, b.$1), mix(a.$2, b.$2), mix(a.$3, b.$3));
  }

  /// Every look has its own way to lose: it peels off, folds, is flicked away, squashed,
  /// flickers or fades.
  Widget _loser(AppLook look, int direction, Widget card) {
    var t = _at(330, 880);
    if (look == AppLook.arcade) t = (t * 6).floor() / 6;
    final eased = look == AppLook.calm
        ? Curves.easeOut.transform(t)
        : Curves.easeOutBack.transform(t);
    // There and back.
    final hit = sin(pi * t);
    final matrix = Matrix4.identity();
    var gray = 0.65;
    var light = 0.86;
    switch (look) {
      case AppLook.stickers:
        matrix
          ..translateByDouble(
            -14 * hit * direction,
            16 * eased - 14 * hit,
            0,
            1,
          )
          ..rotateZ((-8 * eased - 9 * hit) * direction * pi / 180);
      case AppLook.stands:
        matrix
          ..setEntry(3, 2, 0.002)
          ..translateByDouble(0, 20 * eased, 0, 1)
          ..rotateX(38 * t * pi / 180);
        light = 0.8;
      case AppLook.buttons:
        matrix
          ..translateByDouble(-10 * hit * direction, 12 * eased, 0, 1)
          ..rotateZ((-11 * eased - 14 * hit) * direction * pi / 180);
        light = 0.75;
      case AppLook.comic:
        matrix
          ..translateByDouble(0, 18 * eased, 0, 1)
          ..rotateZ((-6 * eased - 8 * hit) * direction * pi / 180)
          ..scaleByDouble(1.02 + 0.2 * hit, 0.94 - 0.2 * hit, 1, 1);
        light = 0.9;
      case AppLook.arcade:
        matrix.translateByDouble(0, 10 * t, 0, 1);
        gray = 1;
        light = 0.7;
      case AppLook.calm:
        matrix
          ..translateByDouble(0, 8 * eased, 0, 1)
          ..scaleByDouble(1 - 0.05 * eased, 1 - 0.05 * eased, 1, 1);
        light = 0.72;
    }
    final isDark =
        look == AppLook.arcade && t > 0 && t < 1 && (t * 6).round().isOdd;
    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: Opacity(
        opacity: isDark ? 0.15 : 1,
        child: ColorFiltered(
          colorFilter: _faded(gray * t, 1 - (1 - light) * t),
          child: card,
        ),
      ),
    );
  }

  static ColorFilter _faded(double gray, double light) {
    final keep = 1 - gray;
    final (r, g, b) = (0.213 * gray, 0.715 * gray, 0.072 * gray);
    return ColorFilter.matrix([
      for (final row in [
        [r + keep, g, b],
        [r, g + keep, b],
        [r, g, b + keep],
      ]) ...[for (final part in row) part * light, 0, 0],
      ...[0, 0, 0, 1, 0],
    ]);
  }

  Widget _medal(AppLook look) {
    final style = AppSkin.of(context).style;
    final topic = widget.topic;
    final isCalm = look == AppLook.calm;
    final isSquare = look == AppLook.arcade;
    final medal = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        Container(
          width: 50,
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: topic == null
                ? const Color(0x55000000)
                : isCalm
                ? CardPaper.of(look).edge
                : SceneInk.chosen,
            borderRadius: BorderRadius.circular(isSquare ? 0 : 25),
            border: isCalm && topic != null
                ? null
                : Border.all(
                    width: 3,
                    color: topic == null ? SceneInk.white : SceneInk.step,
                  ),
          ),
          child: topic == null
              ? const Text(
                  '?',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 28,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    color: SceneInk.white,
                  ),
                )
              : TopicIcon(topic, size: 31, color: SceneInk.step),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 128),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: SceneInk.white,
                borderRadius: BorderRadius.circular(
                  style.controlRadius.clamp(0, 14),
                ),
                border: isCalm
                    ? null
                    : Border.all(width: 2, color: SceneInk.step),
              ),
              child: Text(
                widget.sign,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 19 * style.displayScale,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: SceneInk.step,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return Positioned(
      key: const ValueKey('medal'),
      left: 166,
      width: 128,
      top: 20,
      child: Center(
        child: PopIn(key: ValueKey(topic), child: medal),
      ),
    );
  }

  /// What the round is worth. It flies to the points of the winner.
  Widget _token(AppLook look) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final winner = widget.winner;
    final isBig = widget.value > 1;
    final flight = widget.stage == CardStage.result && winner != null
        ? _at(750, 1450)
        : 0.0;
    final away = Curves.easeInOut.transform(
      ((flight - 0.35) / 0.65).clamp(0, 1),
    );
    final scale = flight < 0.35 ? 1 + 0.5 * flight / 0.35 : 1.5 - 1.1 * away;
    final direction = winner == CardRoundWinner.me ? -1 : 1;
    return Positioned(
      key: const ValueKey('token'),
      left: 204 + 150 * away * direction,
      top: 150 - 190 * away,
      width: 52,
      height: 52,
      child: Opacity(
        opacity: (1 - away * away).clamp(0, 1),
        child: Transform.scale(
          scale: scale * (isBig ? 1.15 : 1),
          child: Semantics(
            label: loc.card_battle_worth(widget.value),
            excludeSemantics: true,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.5,
                  colors: isBig
                      ? const [Color(0xFFFF7A63), Color(0xFFD2301B)]
                      : const [Color(0xFFFFD02E), Color(0xFFE59500)],
                  stops: const [0.8, 0.84],
                ),
                borderRadius: BorderRadius.circular(
                  look == AppLook.arcade ? 0 : 26,
                ),
                border: Border.all(color: SceneInk.step, width: 3),
              ),
              child: Text(
                '+${widget.value}',
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 23 * style.displayScale,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: isBig ? SceneInk.white : SceneInk.step,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _burst(AppLook look) {
    final t = _at(300, 920);
    if (widget.stage != CardStage.result || t == 0 || t == 1) {
      return const SizedBox.shrink();
    }
    final scale = t < 0.45
        ? 1.25 * Curves.easeOut.transform(t / 0.45)
        : 1.25 + 0.1 * (t - 0.45);
    return Positioned(
      left: 165,
      top: 105,
      width: 130,
      height: 130,
      child: IgnorePointer(
        child: Opacity(
          opacity: t < 0.75 ? 1 : (1 - t) / 0.25,
          child: Transform.rotate(
            angle: (-40 + 48 * t) * pi / 180,
            child: Transform.scale(
              scale: scale,
              child: CustomPaint(painter: _BurstPainter(look)),
            ),
          ),
        ),
      ),
    );
  }

  static String _inLines(String text) {
    if (text.length <= 18) return text;
    // At the space that is nearest to the middle.
    var best = -1;
    for (var i = text.indexOf(' '); i >= 0; i = text.indexOf(' ', i + 1)) {
      if (best < 0 ||
          (i * 2 - text.length).abs() < (best * 2 - text.length).abs()) {
        best = i;
      }
    }
    return best < 0 ? text : text.replaceRange(best, best + 1, '\n');
  }

  Widget _verdict(BuildContext context) {
    final style = AppSkin.of(context).style;
    final text = widget.verdict;
    if (text == null) return const SizedBox.shrink();
    return Positioned(
      // Between the crests, so that they and every number can be seen.
      left: 134,
      right: 134,
      top: 112,
      height: 58,
      child: PopIn(
        delay: Duration(milliseconds: widget.winner == null ? 0 : 500),
        child: Transform.rotate(
          angle: -2 * pi / 180,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              liveRegion: true,
              child: OutlinedText(
                // A long one is larger in two lines.
                _inLines(text),
                maxLines: 2,
                style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                  fontSize: 40 * style.displayScale,
                  fontWeight: style.numberWeight,
                  height: 1.1,
                  color: widget.winner == CardRoundWinner.me
                      ? SceneInk.chosen
                      : SceneInk.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card thrown on the table, from the side of its player.
class _SlideIn extends StatefulWidget {
  const _SlideIn({super.key, required this.direction, required this.child});

  /// -1 from the left, 1 from the right.
  final int direction;
  final Widget child;

  @override
  State<_SlideIn> createState() => _SlideInState();
}

class _SlideInState extends State<_SlideIn>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: CardBattleScene._slide,
  );
  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
    } else {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPixel = AppSkin.of(context).look == AppLook.arcade;
    return AnimatedBuilder(
      animation: _time,
      child: widget.child,
      builder: (context, child) {
        final left =
            1 -
            (isPixel
                ? (_time.value * 6).floor() / 6
                : Curves.easeOutBack.transform(_time.value));
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(190 * left * widget.direction, 60 * left, 0, 1)
            ..rotateZ(30 * left * widget.direction * pi / 180),
          child: child,
        );
      },
    );
  }
}

/// The flash of the strike.
class _BurstPainter extends CustomPainter {
  const _BurstPainter(this.look);

  final AppLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final (outer, inner) = switch (look) {
      AppLook.stickers => (const Color(0xFFFFD02E), SceneInk.white),
      AppLook.stands => (const Color(0xFFFF7D5E), const Color(0xFFFFD98A)),
      AppLook.buttons => (const Color(0xFFF0C64A), SceneInk.white),
      AppLook.comic => (SceneInk.chosen, SceneInk.white),
      AppLook.arcade => (const Color(0xFFFF5C7A), const Color(0xFFFFE08A)),
      AppLook.calm => (const Color(0xFFE3C27E), const Color(0xFF7A1B3D)),
    };
    Path star(double scale) => Path()
      ..addPolygon([
        for (var i = 0; i < 24; i++)
          size.center(Offset.zero) +
              Offset.fromDirection(
                i * pi / 12,
                (i.isOdd
                        ? 34
                        : i % 4 == 0
                        ? 60
                        : 50) *
                    scale,
              ),
      ], true);
    if (look != AppLook.calm) {
      canvas.drawPath(
        star(1),
        Paint()
          ..color = CardPaper.of(look).ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas
      ..drawPath(star(1), Paint()..color = outer)
      ..drawPath(star(0.55), Paint()..color = inner);
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => look != oldDelegate.look;
}
