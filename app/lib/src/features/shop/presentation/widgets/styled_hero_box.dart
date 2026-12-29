import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';
import 'celebration_painter.dart';
import 'shop_art.dart';

/// A hero box with a card and a celebration from the shop behind its content.
///
/// The celebration plays once and stays as it ended; with animations switched off
/// only its end is shown. A card brings its own colours, the same in every look,
/// and so does a celebration without a card.
class StyledHeroBox extends StatefulWidget {
  const StyledHeroBox({
    super.key,
    this.card,
    this.celebration,
    this.rounds = 1,
    this.restAt = 1,
    this.canReplay = true,
    required this.child,
  });

  final ShopProduct? card;
  final ShopProduct? celebration;

  /// How many times the celebration plays.
  final int rounds;

  /// Where it stops after that, from 0 to 1: a small picture of it in the shop
  /// stays at its best moment.
  final double restAt;

  /// Whether a tap plays the celebration again.
  final bool canReplay;
  final Widget child;

  @override
  State<StyledHeroBox> createState() => _StyledHeroBoxState();
}

class _StyledHeroBoxState extends State<StyledHeroBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(
      vsync: this,
      duration: CelebrationPainter.duration,
    );
  }

  Future<void> _play() async {
    if (widget.celebration == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = widget.restAt;
    } else {
      try {
        for (var round = 1; round < widget.rounds; round++) {
          await _progress.forward(from: 0).orCancel;
        }
        _progress.value = 0;
        await _progress
            .animateTo(
              widget.restAt,
              duration: CelebrationPainter.duration * widget.restAt,
            )
            .orCancel;
      } on TickerCanceled {
        // Started again, or gone.
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    _play();
  }

  @override
  void didUpdateWidget(StyledHeroBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.celebration != widget.celebration) _play();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledHeroBox(:card, :celebration) = widget;
    Widget box = HeroBox(
      background: card == null && celebration == null
          ? null
          : CustomPaint(
              painter: ChallengeCardPainter(card ?? celebration!),
              foregroundPainter: celebration == null
                  ? null
                  : CelebrationPainter(celebration, _progress),
            ),
      child: widget.child,
    );
    if (celebration != null && widget.canReplay) {
      box = GestureDetector(
        excludeFromSemantics: true,
        onTap: _play,
        child: box,
      );
    }
    final colors = CardColors.of(card ?? celebration);
    if (colors == null) return box;
    final theme = Theme.of(context);
    final skin = AppSkin.of(context);
    return Theme(
      data: theme.copyWith(
        extensions: [
          ...theme.extensions.values.where((other) => other is! AppSkin),
          skin.copyWith(
            palette: skin.palette.withHero(
              hero: colors.back.first,
              onHero: colors.onBack,
              heroFigure: colors.figure,
            ),
          ),
        ],
      ),
      child: box,
    );
  }
}
