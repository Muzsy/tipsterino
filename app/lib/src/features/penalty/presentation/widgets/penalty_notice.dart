import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/shared/theme/app_look.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';

import 'penalty_figure.dart';
import 'penalty_scene.dart';

typedef PenaltyAction = ({String label, VoidCallback? onTap});

/// Both players without a game: before it starts, or when it does not.
class PenaltyNotice extends StatelessWidget {
  const PenaltyNotice({
    super.key,
    required this.me,
    required this.opponent,
    required this.title,
    required this.text,
    required this.actions,
    this.isWaiting = false,
  });

  final FriendProfile me;
  final FriendProfile opponent;
  final String title;
  final String text;

  /// The first one is the main one, unless it only stops the waiting.
  final List<PenaltyAction> actions;

  /// Whether something is about to happen by itself.
  final bool isWaiting;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      children: [
        PenaltyFigures(
          colors: skin.style.friendScene,
          left: PenaltyFigure(profile: me, pose: PenaltyPose.up),
          right: PenaltyFigure(profile: opponent, pose: PenaltyPose.ready),
          middle: PopIn(
            delay: const Duration(milliseconds: 300),
            child: SvgPicture.asset(
              skin.look.versusAsset,
              width: 52,
              excludeFromSemantics: true,
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: PenaltyScene.maxWidth),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  Text(text, textAlign: TextAlign.center),
                  if (isWaiting) const LinearProgressIndicator(),
                  for (final (index, action) in actions.indexed)
                    if (index == 0 && !isWaiting)
                      FilledButton(
                        onPressed: action.onTap,
                        child: Text(action.label),
                      )
                    else
                      OutlinedButton(
                        onPressed: action.onTap,
                        child: Text(action.label),
                      ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Two players beside each other on the ground of a scene.
class PenaltyFigures extends StatelessWidget {
  const PenaltyFigures({
    super.key,
    required this.colors,
    required this.left,
    required this.right,
    this.middle,
    this.overlay,
  });

  final SceneColors colors;
  final Widget left;
  final Widget right;
  final Widget? middle;

  /// Over all of it.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    // On a low screen the buttons below need the place.
    final height = MediaQuery.heightOf(context) < 680 ? 160.0 : 210.0;
    return SizedBox(
      height: height,
      child: SceneGround(
        colors: colors,
        child: Positioned.fill(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 150,
                          child: PopIn(
                            from: const Offset(-0.6, 0),
                            child: left,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 72,
                        height: height,
                        child: Center(child: middle),
                      ),
                      Expanded(
                        child: SizedBox(
                          height: 150,
                          child: PopIn(
                            from: const Offset(0.6, 0),
                            child: right,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (overlay case final overlay?) Positioned.fill(child: overlay),
            ],
          ),
        ),
      ),
    );
  }
}
