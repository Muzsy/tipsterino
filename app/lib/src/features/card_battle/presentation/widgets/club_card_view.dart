import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';
import 'package:tipsterino/src/shared/theme/team_colors.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../../domain/card_battle.dart';
import '../card_battle_labels.dart';
import 'card_name.dart';
import 'card_paper.dart';
import 'topic_icon.dart';

/// A large card on the table.
class ClubCardView extends StatelessWidget {
  const ClubCardView({
    super.key,
    required this.card,
    required this.isPrevious,
    this.topic,
  });

  final ClubCard card;
  final bool isPrevious;

  /// What counts now.
  final CardTopic? topic;

  static const size = Size(150, 200);

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final AppSkin(:look, :style) = AppSkin.of(context);
    final paper = CardPaper.of(look);
    final display = Theme.of(context).textTheme.titleLarge!;
    return Semantics(
      container: true,
      label: loc.cardLabel(card, isPrevious: isPrevious),
      excludeSemantics: true,
      child: _Paper(
        paper: paper,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Picture(card: card, paper: paper, hasPattern: true),
                ),
                SizedBox(
                  height: 34,
                  child: ColoredBox(
                    color: paper.nameGround ?? paper.ground,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: CardName(
                        cardName(card),
                        style: display.copyWith(
                          fontSize: 20 * style.displayScale,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: paper.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final topic in CardTopic.values)
                  _row(loc, display, style, paper, topic),
              ],
            ),
            // A ticket that can be torn.
            if (look == AppLook.stands)
              for (final x in [-0.5, 0.5])
                Align(
                  alignment: Alignment(x * 2, 0),
                  child: FractionalTranslation(
                    translation: Offset(x, -0.4),
                    child: const SizedBox.square(
                      dimension: 13,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFF0D3A45),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    AppLocalizations loc,
    TextStyle display,
    LookStyle style,
    CardPaper paper,
    CardTopic topic,
  ) {
    final isOn = topic == this.topic;
    final color = isOn ? SceneInk.step : paper.ink;
    return Container(
      height: 25,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: isOn ? SceneInk.chosen : null,
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.14))),
      ),
      child: Opacity(
        opacity: this.topic == null || isOn ? 1 : 0.6,
        child: Row(
          spacing: 5,
          children: [
            TopicIcon(topic, size: 16, color: color),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  loc.cardTopicShort(topic, isPrevious: isPrevious),
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ),
            if (topic == CardTopic.form)
              if (card.results case final results?) _Bars(results, paper),
            Text(
              loc.cardValue(card, topic),
              textScaler: TextScaler.noScaling,
              style: display.copyWith(
                fontSize: (isOn ? 23 : 20) * style.displayScale,
                fontWeight: FontWeight.w800,
                height: 1,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The last five matches: a full bar for a win, a short one for a defeat.
class _Bars extends StatelessWidget {
  const _Bars(this.results, this.paper);

  final String results;
  final CardPaper paper;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 15,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 1.5,
      children: [
        for (final result in results.split(''))
          SizedBox(
            width: 4,
            height: switch (result) {
              'W' => 15,
              'D' => 8,
              _ => 4,
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: switch (result) {
                  'W' => paper.win,
                  'D' => CardPaper.draw,
                  _ => paper.loss,
                },
                borderRadius: BorderRadius.circular(
                  paper.radius == 0 ? 0 : 1.5,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Paper extends StatelessWidget {
  const _Paper({required this.paper, required this.child, this.ground});

  final CardPaper paper;
  final Color? ground;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: ClubCardView.size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: paper.edge,
        borderRadius: BorderRadius.circular(paper.radius),
        boxShadow: paper.shadows,
      ),
      child: Padding(
        padding: EdgeInsets.all(paper.edgeWidth),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            (paper.radius - paper.edgeWidth).clamp(0, 20),
          ),
          child: ColoredBox(color: ground ?? paper.ground, child: child),
        ),
      ),
    ),
  );
}

/// The club in its colours.
class _Picture extends StatelessWidget {
  const _Picture({
    required this.card,
    required this.paper,
    this.hasPattern = false,
    this.isPale = false,
    this.height,
  });

  final ClubCard card;
  final CardPaper paper;
  final bool hasPattern;
  final double? height;

  /// A light ground, on which a small crest stands out.
  final bool isPale;

  @override
  Widget build(BuildContext context) {
    final colors = TeamColors.of(card.club);
    // White needs something to stand on.
    final main = colors.main.computeLuminance() > 0.9
        ? colors.second
        : colors.main;
    final isLight = isPale || paper.hasPalePicture;
    final isDarkClub =
        _isDark(colors.main) ||
        colors.pattern != TeamPattern.plain && _isDark(colors.second);
    final darkClubGround = isDarkClub ? paper.darkClubGround : null;
    // On a pale card a dark club is already easy to see.
    final hasDarkCard = paper.ground.computeLuminance() < 0.5;
    return ColoredBox(
      color: darkClubGround != null && (!isPale || hasDarkCard)
          ? darkClubGround
          : isLight
          ? Color.lerp(paper.ground, main, isPale ? 0.22 : 0.3)!
          : Color.lerp(paper.pictureShade, main, paper.pictureStrength)!,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPattern) _Pattern(color: isLight ? main : SceneInk.white),
          Center(child: TeamPicture(card.club, height: height ?? paper.crest)),
        ],
      ),
    );
  }
}

/// Black, navy and the like.
bool _isDark(Color color) => color.computeLuminance() < 0.05;

class _Pattern extends StatelessWidget {
  const _Pattern({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Image.asset(
    AppSkin.of(context).look.patternAsset,
    fit: BoxFit.cover,
    color: color,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    gaplessPlayback: true,
  );
}

/// A card that shows its back.
class CardBack extends StatelessWidget {
  const CardBack({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final AppSkin(:look, :style) = AppSkin.of(context);
    final paper = CardPaper.of(look);
    final colors = style.lessScene;
    return Semantics(
      container: true,
      label: loc.card_battle_card_back,
      child: _Paper(
        paper: paper,
        ground: colors.ground,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Pattern(color: colors.text),
            Padding(
              padding: const EdgeInsets.all(8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(paper.radius * 0.7),
                  border: Border.all(
                    width: 2.5,
                    color: colors.text.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
            Center(
              child: SvgPicture.asset(
                look.ballAsset,
                width: 72,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Where a card will be.
class CardSlot extends StatelessWidget {
  const CardSlot({super.key, this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final paper = CardPaper.of(AppSkin.of(context).look);
    final text = this.text;
    return SizedBox.fromSize(
      size: ClubCardView.size,
      child: CustomPaint(
        painter: _SlotPainter(paper.radius),
        child: text == null
            ? null
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: SceneInk.white,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _SlotPainter extends CustomPainter {
  const _SlotPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(shape, Paint()..color = const Color(0x990B1330));
    final edge = Paint()
      ..color = SceneInk.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final metric
        in (Path()..addRRect(shape.deflate(1.5))).computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 13) {
        canvas.drawPath(metric.extractPath(at, at + 8), edge);
      }
    }
  }

  @override
  bool shouldRepaint(_SlotPainter oldDelegate) => radius != oldDelegate.radius;
}

/// A card in the hand: the club, its whole name, and the three numbers.
class HandCard extends StatelessWidget {
  const HandCard({
    super.key,
    required this.card,
    required this.isPrevious,
    required this.isChosen,
    required this.onTap,
    required this.pictureHeight,
    this.topic,
  });

  final ClubCard card;
  final bool isPrevious;
  final CardTopic? topic;
  final bool isChosen;

  /// Null while no card can be laid.
  final VoidCallback? onTap;

  /// The place of the crest.
  final double pictureHeight;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final AppSkin(:look, :style, :palette) = AppSkin.of(context);
    final paper = CardPaper.of(look);
    final display = Theme.of(context).textTheme.titleLarge!;
    final edge = look == AppLook.stickers || look == AppLook.stands
        ? paper.ink
        : paper.edge;
    final radius = BorderRadius.circular(paper.radius.clamp(0, 10));
    return Semantics(
      container: true,
      button: true,
      selected: isChosen,
      enabled: onTap != null,
      label: loc.cardLabel(card, isPrevious: isPrevious),
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, isChosen ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            if (isChosen) ...[
              const BoxShadow(color: Color(0x33000000), offset: Offset(0, 7)),
              BoxShadow(color: palette.accent, spreadRadius: 3),
            ],
          ],
        ),
        child: Material(
          color: paper.ground,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: edge,
              width: look == AppLook.calm ? 1.5 : 2,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: pictureHeight,
                    child: _Picture(
                      card: card,
                      paper: paper,
                      height:
                          (pictureHeight - 5) * (paper.crest < 50 ? 0.85 : 1),
                      isPale: true,
                    ),
                  ),
                  SizedBox(
                    height: 28,
                    child: ColoredBox(
                      color: paper.nameGround ?? paper.ground,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: CardName(
                          cardName(card),
                          style: display.copyWith(
                            fontSize: 16.5 * style.displayScale,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: paper.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: paper.ink.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final topic in CardTopic.values)
                          Expanded(
                            child: _number(loc, display, style, paper, topic),
                          ),
                      ],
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

  Widget _number(
    AppLocalizations loc,
    TextStyle display,
    LookStyle style,
    CardPaper paper,
    CardTopic topic,
  ) {
    final isOn = topic == this.topic;
    final color = isOn ? SceneInk.step : paper.ink;
    return ColoredBox(
      color: isOn ? SceneInk.chosen : const Color(0x00000000),
      child: Opacity(
        opacity: this.topic == null || isOn ? 1 : 0.6,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                TopicIcon(topic, size: 11, color: color),
                Text(
                  loc.cardValue(card, topic),
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: display.copyWith(
                    fontSize: 14 * style.displayScale,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
