import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/core/time/clock_provider.dart';
import 'package:tipsterino/src/features/challenges/presentation/state/challenges_providers.dart';
import 'package:tipsterino/src/features/cups/cups.dart';
import 'package:tipsterino/src/features/cups/domain/cup.dart';
import 'package:tipsterino/src/features/cups/presentation/widgets/trophy_picture.dart';
import 'package:tipsterino/src/features/guide/guide.dart';
import 'package:tipsterino/src/features/machine/presentation/state/machine_providers.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/section_title.dart';

import 'play_scene.dart';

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
          _Poster(
            colors: style.friendScene,
            scene: const _FriendScene(),
            title: loc.play_new_friend,
            hint: canChallenge
                ? loc.play_new_friend_hint
                : loc.play_new_friend_used,
            route: canChallenge ? 'newChallenge' : null,
            isFlat: count == 1,
          ),
          if (hasMachine)
            _Poster(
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
              route: canStart ? 'newMachineGame' : null,
            ),
          if (hasCups)
            _Poster(
              colors: style.cupScene,
              scene: const _CupScene(),
              title: loc.cups_new,
              hint: loc.cups_new_hint,
              route: 'newCup',
              isFlat: lastIsAlone,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(loc.play_new),
            GuideTarget(
              spot: GuideSpot.newGame,
              child: PlayGrid(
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

class _Poster extends StatelessWidget {
  const _Poster({
    required this.colors,
    required this.scene,
    required this.title,
    required this.hint,
    required this.route,
    this.isFlat = false,
  });

  final SceneColors colors;
  final Widget scene;
  final String title;
  final String hint;

  /// Null while it cannot be started.
  final String? route;

  /// Whether the scene is beside the text and not above it.
  final bool isFlat;

  static const _sceneHeight = 136.0;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    final route = this.route;
    final text = Padding(
      padding: EdgeInsets.all(isFlat ? 16 : 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            title,
            style: textTheme.titleLarge?.copyWith(color: colors.text),
          ),
          Text(hint, style: textTheme.bodySmall?.copyWith(color: colors.text)),
        ],
      ),
    );
    final scene = Opacity(opacity: route == null ? 0.6 : 1, child: this.scene);
    return Card(
      clipBehavior: Clip.antiAlias,
      color: colors.ground,
      shape: RoundedRectangleBorder(
        borderRadius: skin.cardRadius,
        side: skin.style.outlineWidth == 0
            ? BorderSide.none
            : BorderSide(
                color: skin.palette.line,
                width: skin.style.outlineWidth,
              ),
      ),
      child: Stack(
        children: [
          if (isFlat)
            SceneGround(
              colors: colors,
              child: DecoratedBox(
                // The pattern fades out behind the text.
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.ground,
                      colors.ground,
                      colors.ground.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.45, 0.8],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: text),
                    SizedBox(
                      width: SceneCanvas.size.width,
                      height: _sceneHeight,
                      child: scene,
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _sceneHeight,
                  child: SceneGround(
                    colors: colors,
                    child: Positioned.fill(child: scene),
                  ),
                ),
                text,
              ],
            ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: route == null ? null : () => context.pushNamed(route),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Two players of the look against each other.
class _FriendScene extends StatelessWidget {
  const _FriendScene();

  @override
  Widget build(BuildContext context) {
    final look = AppSkin.of(context).look;
    return SceneCanvas(
      children: [
        for (final (name, from, delay) in [
          ('left', const Offset(-0.6, 0), 0),
          ('right', const Offset(0.6, 0), 100),
          ('middle', Offset.zero, 300),
        ])
          Positioned.fill(
            child: PopIn(
              from: from,
              delay: Duration(milliseconds: delay),
              child: SvgPicture.asset(look.playAsset(name)),
            ),
          ),
      ],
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
    return SceneCanvas(
      children: [
        Positioned.fill(
          child: PopIn(
            from: const Offset(0.6, 0),
            child: SvgPicture.asset(skin.look.playAsset('robot_scene')),
          ),
        ),
        Positioned(
          left: 8,
          top: 8,
          child: PopIn(
            delay: const Duration(milliseconds: 400),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 84),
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

class _CupScene extends StatelessWidget {
  const _CupScene();

  @override
  Widget build(BuildContext context) => const SceneCanvas(
    children: [
      Positioned(
        left: 4,
        bottom: 6,
        child: PopIn(
          delay: Duration(milliseconds: 100),
          child: TrophyPicture(CupTrophy.ball, height: 78),
        ),
      ),
      Positioned(
        right: 4,
        bottom: 6,
        child: PopIn(
          delay: Duration(milliseconds: 200),
          child: TrophyPicture(CupTrophy.stars, height: 78),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 2,
        child: Center(
          child: PopIn(child: TrophyPicture(CupTrophy.classic, height: 118)),
        ),
      ),
    ],
  );
}
