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
    this.isPlain = false,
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

  /// Without text over it: the picture of a card is as bright as it can be.
  final bool isPlain;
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
    final colors = CardColors.of(card ?? celebration);
    Widget box = HeroBox(
      background: card == null && celebration == null
          ? null
          : CustomPaint(
              painter: colors?.picture == null
                  ? ChallengeCardPainter(card ?? celebration!)
                  : null,
              foregroundPainter: celebration == null
                  ? null
                  : CelebrationPainter(celebration, _progress),
              child: switch (colors?.picture) {
                final picture? => _CardPicture(
                  picture,
                  shade: widget.isPlain ? null : colors!.back.first,
                ),
                null => null,
              },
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
    if (colors == null) return box;
    var theme = Theme.of(context);
    if (colors.picture != null) {
      theme = theme.copyWith(
        textTheme: _glowing(theme.textTheme, colors.back.first),
      );
    }
    if (colors.picture != null) {
      box = DefaultTextStyle.merge(
        style: TextStyle(shadows: _glow(colors.back.first)),
        child: box,
      );
    }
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

class _CardPicture extends StatelessWidget {
  const _CardPicture(this.name, {required this.shade});

  final String name;

  /// Over the picture, behind the text. Null for none.
  final Color? shade;

  @override
  Widget build(BuildContext context) {
    final picture = Image.asset(
      'assets/shop/cards/$name${shade == null ? '_small' : ''}.webp',
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
    return shade == null
        ? picture
        : DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(color: shade!.withValues(alpha: 0.35)),
            child: picture,
          );
  }
}

List<Shadow> _glow(Color color) => [
  for (final blur in const [2.0, 4.0, 8.0])
    Shadow(color: color, blurRadius: blur),
];

/// Text that can be read on every part of a picture.
TextTheme _glowing(TextTheme styles, Color color) {
  TextStyle? glow(TextStyle? style) => style?.copyWith(shadows: _glow(color));
  return TextTheme(
    displayLarge: glow(styles.displayLarge),
    displayMedium: glow(styles.displayMedium),
    displaySmall: glow(styles.displaySmall),
    headlineLarge: glow(styles.headlineLarge),
    headlineMedium: glow(styles.headlineMedium),
    headlineSmall: glow(styles.headlineSmall),
    titleLarge: glow(styles.titleLarge),
    titleMedium: glow(styles.titleMedium),
    titleSmall: glow(styles.titleSmall),
    bodyLarge: glow(styles.bodyLarge),
    bodyMedium: glow(styles.bodyMedium),
    bodySmall: glow(styles.bodySmall),
    labelLarge: glow(styles.labelLarge),
    labelMedium: glow(styles.labelMedium),
    labelSmall: glow(styles.labelSmall),
  );
}
