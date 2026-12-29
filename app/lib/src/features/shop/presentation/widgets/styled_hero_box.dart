import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/hero_box.dart';

import '../../domain/shop.dart';
import '../shop_colors.dart';
import 'shop_art.dart';

/// A hero box with a card and a celebration from the shop behind its content.
///
/// The celebration plays once and stays as it ended; with animations switched off
/// only its end is shown. A card brings its own colours, the same in every look;
/// what is drawn where text stands is faint, so it stays readable.
class StyledHeroBox extends StatefulWidget {
  const StyledHeroBox({
    super.key,
    this.card,
    this.celebration,
    this.restAt = 1,
    required this.child,
  });

  final ShopProduct? card;
  final ShopProduct? celebration;

  /// Where the celebration stops, from 0 to 1: a small picture of it in the shop
  /// stays at its best moment.
  final double restAt;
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
      duration: const Duration(seconds: 4),
    );
  }

  void _play() {
    if (widget.celebration == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = widget.restAt;
    } else {
      _progress
        ..value = 0
        ..animateTo(widget.restAt);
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
    final box = HeroBox(
      background: card == null && celebration == null
          ? null
          : CustomPaint(
              painter: card == null ? null : ChallengeCardPainter(card),
              foregroundPainter: celebration == null
                  ? null
                  : CelebrationPainter(celebration, _progress),
            ),
      child: widget.child,
    );
    final colors = CardColors.of(card);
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
