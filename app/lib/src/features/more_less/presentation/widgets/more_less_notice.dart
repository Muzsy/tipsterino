import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/theme/scene_ink.dart';

import 'more_less_scene.dart';

typedef MoreLessAction = ({String label, VoidCallback? onTap});

/// A page of the game without a question: a scene, what it is about and what can be
/// done.
class MoreLessNotice extends StatelessWidget {
  const MoreLessNotice({
    super.key,
    required this.top,
    required this.title,
    this.text,
    this.actions = const [],
    this.isWaiting = false,
    this.details = const [],
  });

  final Widget top;
  final String title;
  final String? text;

  /// The first one is the main one.
  final List<MoreLessAction> actions;

  /// Whether something is about to happen by itself.
  final bool isWaiting;

  /// Between the text and the actions.
  final List<Widget> details;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    return ListView(
      children: [
        top,
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: MoreLessScene.maxWidth),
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
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  if (text != null) Text(text, textAlign: TextAlign.center),
                  if (isWaiting) const LinearProgressIndicator(),
                  ...details,
                  for (final (index, action) in actions.indexed)
                    if (index == 0)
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

/// A large score between two players.
class MoreLessScore extends StatelessWidget {
  const MoreLessScore(this.text, {super.key, this.label});

  final String text;

  /// For a screen reader.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final style = AppSkin.of(context).style;
    return Semantics(
      label: label,
      excludeSemantics: label != null,
      child: FittedBox(
        child: OutlinedText(
          text,
          style: Theme.of(context).textTheme.headlineSmall!.copyWith(
            fontSize: 44 * style.displayScale,
            fontWeight: style.numberWeight,
            height: 1.1,
            color: SceneInk.white,
          ),
        ),
      ),
    );
  }
}
