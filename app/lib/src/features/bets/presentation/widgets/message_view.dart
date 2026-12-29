import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';
import 'package:tipsterino/src/shared/widgets/scene.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';
import 'package:tipsterino/src/shared/widgets/scoreboard.dart';
import 'package:tipsterino/src/shared/widgets/speech_bubble.dart';

/// What is drawn above a [MessageView].
enum MessageScene {
  robot,

  /// The robot, while nothing has happened yet.
  quiet,

  /// The robot, when something failed.
  error,
  ticket,
  friends,
  challenge,
  chat,
  games,
}

/// A drawing of the look with a text and an optional button, for empty and error
/// states.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    this.scene = MessageScene.robot,
    required String this.text,
    this.hint,
    this.actionLabel,
    this.onAction,
  });

  /// Something could not be loaded. Without a [text] it does not say what.
  const MessageView.error({super.key, this.text, required VoidCallback onRetry})
    : scene = MessageScene.error,
      hint = null,
      actionLabel = null,
      onAction = onRetry;

  final MessageScene scene;
  final String? text;

  /// Below the text, in smaller letters.
  final String? hint;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const _maxWidth = 440.0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = AppSkin.of(context).style;
    final textTheme = Theme.of(context).textTheme;
    final isError = scene == MessageScene.error;
    final hint = isError ? loc.load_error_hint : this.hint;
    final actionLabel = isError ? loc.common_retry : this.actionLabel;
    final colors = switch (scene) {
      MessageScene.robot ||
      MessageScene.quiet ||
      MessageScene.error => style.machineScene,
      MessageScene.games => style.cupScene,
      _ => style.friendScene,
    };
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              ScenePanel(
                colors: colors,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: SizedBox(height: 144, child: _Scene(scene)),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: FadedGround(
                        colors: colors,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                          child: Column(
                            spacing: 4,
                            children: [
                              Text(
                                text ?? loc.load_error,
                                textAlign: TextAlign.center,
                                style:
                                    (hint == null
                                            ? textTheme.titleMedium
                                            : textTheme.titleLarge)
                                        ?.copyWith(color: colors.text),
                              ),
                              if (hint != null)
                                Text(
                                  hint,
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colors.text,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (actionLabel != null)
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene(this.scene);

  final MessageScene scene;

  static const _friendsWidth = 220.0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    const somebody = Padding(
      padding: EdgeInsets.fromLTRB(0, 38, 22, 0),
      child: _Drawing('somebody', height: 76),
    );
    return switch (scene) {
      MessageScene.robot => const _Robot(),
      MessageScene.quiet => _Robot(line: loc.robot_quiet),
      MessageScene.error => _Robot(line: loc.robot_load_error, isTilted: true),
      MessageScene.ticket => const FriendScene(
        width: _friendsWidth,
        middle: SizedBox.shrink(),
        right: Padding(
          padding: EdgeInsets.fromLTRB(0, 16, 24, 0),
          child: RotationTransition(
            turns: AlwaysStoppedAnimation(8 / 360),
            child: _Drawing('ticket', height: 108),
          ),
        ),
      ),
      MessageScene.friends => const FriendScene(
        width: _friendsWidth,
        middle: SizedBox.shrink(),
        right: somebody,
      ),
      MessageScene.challenge => const FriendScene(
        width: _friendsWidth,
        right: somebody,
      ),
      MessageScene.chat => const FriendScene(
        width: _friendsWidth,
        middle: Align(
          alignment: Alignment.topCenter,
          child: _Drawing('chat', height: 64),
        ),
      ),
      MessageScene.games => const SceneCanvas(
        drawings: ['assets/play/empty_shelf.svg'],
        children: [
          Positioned.fill(
            child: PopIn(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: _Drawing('empty_shelf', height: 112),
              ),
            ),
          ),
        ],
      ),
    };
  }
}

class _Drawing extends StatelessWidget {
  const _Drawing(this.name, {required this.height});

  final String name;
  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/play/$name.svg',
    height: height,
    excludeFromSemantics: true,
  );
}

class _Robot extends StatelessWidget {
  const _Robot({this.line, this.isTilted = false});

  /// What it says.
  final String? line;
  final bool isTilted;

  static const _width = 240.0;

  @override
  Widget build(BuildContext context) {
    final line = this.line;
    const robot = PopIn(from: Offset(0, 0.6), child: RobotPicture(height: 116));
    return SceneCanvas(
      width: _width,
      drawings: [AppSkin.of(context).look.playAsset('robot')],
      children: [
        Positioned(
          left: line == null ? 0 : 60,
          right: 0,
          bottom: 0,
          child: Center(
            child: isTilted
                ? const RotationTransition(
                    turns: AlwaysStoppedAnimation(-7 / 360),
                    child: robot,
                  )
                : robot,
          ),
        ),
        if (line != null)
          Positioned(
            left: 0,
            top: 0,
            child: PopIn(
              delay: const Duration(milliseconds: 400),
              child: SpeechBubble(line),
            ),
          ),
      ],
    );
  }
}
