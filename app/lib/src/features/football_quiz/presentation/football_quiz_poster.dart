import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

class FootballQuizPoster extends StatelessWidget {
  const FootballQuizPoster({
    super.key,
    required this.isFlat,
    this.onTap,
    this.compact = false,
  });

  final bool isFlat;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final skin = AppSkin.of(context);
    final colors = skin.style.cupScene;
    return ScenePoster(
      colors: colors,
      title: loc.football_quiz_title,
      hint: loc.football_quiz_hint,
      isFlat: isFlat,
      compact: compact,
      isPale: false,
      onTap: onTap,
      scene: FootballQuizArtwork(
        borderColor: colors.text,
        animate: true,
      ),
    );
  }
}

/// Whistle, question card, and ball artwork shared by the poster and quiz card.
class FootballQuizArtwork extends StatelessWidget {
  const FootballQuizArtwork({
    super.key,
    required this.borderColor,
    this.animate = false,
  });

  final Color borderColor;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final card = Transform.rotate(
      angle: 0.14,
      child: Container(
        width: 76,
        height: 91,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(color: borderColor, width: 2),
          borderRadius: skin.cardRadius,
        ),
        child: Icon(
          Icons.question_mark_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: 52,
        ),
      ),
    );
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 164,
          height: 136,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 18,
                top: 28,
                child: Transform.rotate(
                  angle: -0.22,
                  child: SvgPicture.asset(
                    'assets/play/whistle.svg',
                    width: 66,
                    height: 66,
                  ),
                ),
              ),
              Positioned(
                right: 17,
                top: 15,
                child: animate
                    ? PopIn(from: const Offset(0, 0.6), child: card)
                    : card,
              ),
              Positioned(
                left: 37,
                bottom: 11,
                child: SvgPicture.asset(skin.look.ballAsset, width: 52),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
