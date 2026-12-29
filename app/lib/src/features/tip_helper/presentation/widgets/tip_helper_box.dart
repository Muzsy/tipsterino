import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/look_picture.dart';

import '../../domain/tip_hint.dart';
import '../state/tip_helper_providers.dart';

/// The facts of the tip helper about a match. A tap on its title folds it to one
/// line. Takes no space when there is nothing to say.
class TipHelperBox extends ConsumerWidget {
  const TipHelperBox({
    super.key,
    required this.fixtureId,
    required this.homeTeam,
    required this.awayTeam,
  });

  final int fixtureId;
  final String homeTeam;
  final String awayTeam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final facts = ref.watch(
      tipHintsProvider.select(
        (hints) => hints.valueOrNull?[fixtureId]?.facts ?? const <TipFact>[],
      ),
    );
    if (facts.isEmpty) return const SizedBox.shrink();

    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isFolded = ref.watch(
      foldedTipHelpersProvider.select((folded) => folded.contains(fixtureId)),
    );
    void toggle() => ref
        .read(foldedTipHelpersProvider.notifier)
        .update(
          (folded) => isFolded
              ? folded.difference({fixtureId})
              : {...folded, fixtureId},
        );

    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: AppSkin.of(context).controlRadius,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: !isFolded,
            child: InkWell(
              onTap: toggle,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  spacing: 8,
                  children: [
                    const _Drawing('clipboard', size: 24),
                    Expanded(
                      child: Text(
                        loc.tip_helper_title,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    Icon(
                      isFolded ? Icons.expand_more : Icons.expand_less,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!isFolded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                spacing: 6,
                children: [for (final fact in facts) _fact(context, loc, fact)],
              ),
            ),
        ],
      ),
    );
  }

  Widget _fact(BuildContext context, AppLocalizations loc, TipFact fact) {
    final theme = Theme.of(context);
    final team = switch (fact.isHome) {
      true => homeTeam,
      false => awayTeam,
      null => null,
    };
    final text = switch (fact) {
      PlaceFact(:final rank, :final otherRank) => loc.tip_helper_place(
        rank,
        otherRank,
      ),
      RunFact(:final run) => loc.tip_helper_run(run.name),
      AbsenceFact(:final count) => loc.tip_helper_absent(count),
      OwnPastFact(past: OwnTipPast(:final tips, :final hits)) =>
        team == null
            ? loc.tip_helper_own_league(hits, tips)
            : loc.tip_helper_own_team(hits, tips),
    };
    return Row(
      spacing: 8,
      children: [
        SizedBox(
          width: 24,
          child: Center(
            child: fact is OwnPastFact || team == null
                ? const _Drawing('own_past', size: 22)
                : TeamPicture(team, height: 20),
          ),
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                if (team != null)
                  TextSpan(
                    text: '$team: ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                TextSpan(text: text),
              ],
            ),
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

/// Of `assets/tip_helper`, only a decoration. The same in every look.
class _Drawing extends StatelessWidget {
  const _Drawing(this.name, {required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/tip_helper/$name.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}
