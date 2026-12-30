import 'package:flutter/material.dart';

import '../theme/app_skin.dart';
import '../theme/scene_ink.dart';

/// What somebody in a drawing says.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble(this.text, {super.key, this.maxWidth});

  final String text;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final style = AppSkin.of(context).style;
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth ?? 100),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SceneInk.white,
        borderRadius: BorderRadius.circular(style.controlRadius.clamp(0, 12)),
        border: style.outlineWidth == 0
            ? null
            : Border.all(color: SceneInk.speech, width: style.outlineWidth),
      ),
      child: Text(
        text,
        // A part of the drawing.
        textScaler: TextScaler.noScaling,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: SceneInk.speech,
          height: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
