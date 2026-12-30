import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/cup_scene.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/features/machine/presentation/widgets/machine_scene.dart';
import 'package:tipsterino/src/features/membership/membership.dart';
import 'package:tipsterino/src/features/penalty/presentation/state/penalty_providers.dart';
import 'package:tipsterino/src/features/penalty/presentation/widgets/penalty_poster.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/menu_page.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';
import 'package:tipsterino/src/shared/widgets/small_label.dart';

/// The games that can be started, one poster for each. With a quick game there are two
/// blocks: those on matches, and those that are over in minutes.
class NewGamePosters extends ConsumerWidget {
  const NewGamePosters({super.key});

  /// From this width all of them are beside each other.
  static const _wideFrom = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final canChallenge = ref.watch(challengesLeftProvider).valueOrNull != 0;
    final hasMachine = ref.watch(machineGamesEnabledProvider);
    final canStart = ref.watch(canStartMachineGameProvider);
    final hasCups = ref.watch(cupsEnabledProvider);
    final cupNeedsMembership = ref.watch(canJoinProvider);
    final hasQuickGames = ref.watch(penaltyEnabledProvider);
    final hintStyle = Theme.of(context).textTheme.bodySmall;
    final now = ref.watchNow();
    final lines = [loc.play_robot_1, loc.play_robot_2, loc.play_robot_3];
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = 1 + (hasMachine ? 1 : 0) + (hasCups ? 1 : 0);
        final columns = constraints.maxWidth >= _wideFrom ? count : 2;
        final lastIsAlone = count % columns == 1 || count == 1;
        final posters = [
          ScenePoster(
            colors: style.friendScene,
            scene: const FriendScene(),
            title: loc.play_new_friend,
            hint: canChallenge
                ? loc.play_new_friend_hint
                : loc.play_new_friend_used,
            onTap: canChallenge
                ? () => context.pushNamed('newChallenge')
                : null,
            isFlat: count == 1,
          ),
          if (hasMachine)
            ScenePoster(
              colors: style.machineScene,
              scene: MachineScene(
                line: canStart
                    ? lines[now.day % lines.length]
                    : loc.play_robot_tomorrow,
              ),
              title: loc.play_new_machine,
              hint: canStart
                  ? loc.play_new_machine_hint
                  : loc.machine_games_used,
              onTap: canStart
                  ? () => context.pushNamed('newMachineGame')
                  : null,
            ),
          if (hasCups)
            ScenePoster(
              colors: style.cupScene,
              scene: const CupScene(),
              title: loc.cups_new,
              hint: loc.cups_new_hint,
              footer: cupNeedsMembership
                  ? SmallLabel(
                      loc.membership_for_members,
                      color: style.cupScene.text,
                    )
                  : null,
              onTap: () => context.pushNamed(
                cupNeedsMembership ? 'membership' : 'newCup',
              ),
              isFlat: lastIsAlone,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(hasQuickGames ? loc.play_tip_games : loc.play_new),
            if (hasQuickGames)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(loc.play_tip_games_hint, style: hintStyle),
              ),
            GuideTarget(
              spot: GuideSpot.newGame,
              child: CardGrid(
                columns: columns,
                fillsLastRow: true,
                children: posters,
              ),
            ),
            if (hasQuickGames) ...[
              SectionTitle(loc.play_quick_games),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(loc.play_quick_games_hint, style: hintStyle),
              ),
              PenaltyPoster(onTap: () => context.pushNamed('penalty')),
            ],
          ],
        );
      },
    );
  }
}
