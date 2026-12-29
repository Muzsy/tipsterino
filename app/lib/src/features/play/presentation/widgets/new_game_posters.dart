import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/cup_scene.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

/// The games that can be started, one poster for each.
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
    final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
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
              scene: _MachineScene(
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
              onTap: () => context.pushNamed('newCup'),
              isFlat: lastIsAlone,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(loc.play_new),
            GuideTarget(
              spot: GuideSpot.newGame,
              child: CardGrid(
                columns: columns,
                fillsLastRow: true,
                children: posters,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The machine and what it says.
class _MachineScene extends StatelessWidget {
  const _MachineScene({required this.line});

  final String line;

  static const _paper = Color(0xFFFFFFFF);
  static const _ink = Color(0xFF111111);

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final robot = skin.look.playAsset('robot_scene');
    return SceneCanvas(
      drawings: [robot],
      children: [
        Positioned.fill(
          child: PopIn(
            from: const Offset(0.6, 0),
            child: SvgPicture.asset(robot),
          ),
        ),
        Positioned(
          left: 6,
          top: 4,
          child: PopIn(
            delay: const Duration(milliseconds: 400),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 100),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(
                  skin.style.controlRadius.clamp(0, 12),
                ),
                border: skin.style.outlineWidth == 0
                    ? null
                    : Border.all(color: _ink, width: skin.style.outlineWidth),
              ),
              child: Text(
                line,
                // A part of the drawing.
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: _ink,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
