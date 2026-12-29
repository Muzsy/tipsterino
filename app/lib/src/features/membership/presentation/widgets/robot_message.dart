import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tipsterino/src/shared/theme/app_skin.dart';
import 'package:tipsterino/src/shared/widgets/pop_in.dart';
import 'package:tipsterino/src/shared/widgets/robot_picture.dart';
import 'package:tipsterino/src/shared/widgets/scene_card.dart';

/// The robot of the look above a text, while there is nothing else to see.
class RobotMessage extends StatelessWidget {
  const RobotMessage({
    super.key,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final skin = AppSkin.of(context);
    final actionLabel = this.actionLabel;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ScenePanel(
          colors: skin.style.friendScene,
          child: SizedBox(
            height: 176,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: [
                const PopIn(child: RobotPicture(height: 140)),
                // Something to play with until then.
                if (actionLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PopIn(
                      from: const Offset(-1, 0),
                      delay: const Duration(milliseconds: 200),
                      child: SvgPicture.asset(
                        skin.look.ballAsset,
                        width: 36,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 16),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ],
    );
  }
}
