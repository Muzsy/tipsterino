import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// One place of a leaderboard. The user's own row is tinted.
class RankingRow extends StatelessWidget {
  const RankingRow({
    super.key,
    required this.place,
    required this.avatar,
    required this.name,
    this.title,
    this.detail,
    required this.score,
    this.isMe = false,
    this.fillsWidth = false,
    this.onTap,
  });

  /// Null for a user without a place yet.
  final int? place;
  final Widget avatar;
  final String name;

  /// What the user goes by, below the name.
  final String? title;

  /// Small text below that.
  final String? detail;
  final String score;
  final bool isMe;

  /// Whether the tint goes to the edges of the card around the list.
  final bool fillsWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final detail = this.detail;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: isMe ? skin.palette.tint : Colors.transparent,
      borderRadius: fillsWidth ? null : skin.controlRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 28),
                child: Text(
                  place?.toString() ?? '–',
                  style: textTheme.titleMedium,
                ),
              ),
              avatar,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: isMe ? textTheme.titleSmall : textTheme.bodyMedium,
                    ),
                    if (title != null)
                      Text(title, style: textTheme.labelMedium),
                    if (detail != null)
                      Text(detail, style: textTheme.bodySmall),
                  ],
                ),
              ),
              Text(score, style: textTheme.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}
