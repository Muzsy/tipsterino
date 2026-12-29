import 'package:flutter/material.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';

/// A ready-made sentence, the way it arrives.
class PhraseBubble extends StatelessWidget {
  const PhraseBubble(this.text, {super.key, this.name, this.isMine = false});

  final String text;

  /// Above the bubble.
  final String? name;

  /// The own ones are on the right.
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final palette = AppSkin.of(context).palette;
    const round = Radius.circular(16);
    const corner = Radius.circular(3);
    final bubble = Align(
      alignment: isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isMine ? palette.primary : palette.raised,
          borderRadius: BorderRadiusDirectional.only(
            topStart: round,
            topEnd: round,
            bottomStart: isMine ? round : corner,
            bottomEnd: isMine ? corner : round,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            text,
            style: TextStyle(color: isMine ? palette.onPrimary : palette.ink),
          ),
        ),
      ),
    );
    if (name case final name?) {
      return Column(
        crossAxisAlignment: isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(name, style: Theme.of(context).textTheme.labelMedium),
          bubble,
        ],
      );
    }
    return bubble;
  }
}
