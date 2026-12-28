import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../../domain/match_card.dart';

/// A drawing and not an emoji character, which needs a font that the app does
/// not have in a browser.
class ReactionIcon extends StatelessWidget {
  const ReactionIcon(this.reaction, {super.key, required this.size});

  final TipReaction reaction;
  final double size;

  static String label(AppLocalizations loc, TipReaction reaction) =>
      switch (reaction) {
        TipReaction.clap => loc.feed_reaction_clap,
        TipReaction.sweat => loc.feed_reaction_sweat,
        TipReaction.fire => loc.feed_reaction_fire,
        TipReaction.shock => loc.feed_reaction_shock,
        TipReaction.target => loc.feed_reaction_target,
        TipReaction.goal => loc.feed_reaction_goal,
        TipReaction.gloves => loc.feed_reaction_gloves,
        TipReaction.party => loc.feed_reaction_party,
        TipReaction.crown => loc.feed_reaction_crown,
        TipReaction.rocket => loc.feed_reaction_rocket,
        TipReaction.hundred => loc.feed_reaction_hundred,
        TipReaction.goat => loc.feed_reaction_goat,
        TipReaction.trophy => loc.feed_reaction_trophy,
        TipReaction.unicorn => loc.feed_reaction_unicorn,
      };

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/reactions/${reaction.name}.svg',
    width: size,
    height: size,
    semanticsLabel: label(AppLocalizations.of(context)!, reaction),
  );
}
