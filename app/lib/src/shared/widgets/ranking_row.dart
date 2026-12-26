import 'package:flutter/material.dart';

import '../theme/app_skin.dart';

/// One place of a leaderboard. The user's own row is tinted.
class RankingRow extends StatelessWidget {
  const RankingRow({
    super.key,
    required this.place,
    required this.avatar,
    required this.name,
    this.detail,
    required this.score,
    this.isMe = false,
    this.onTap,
  });

  /// Null for a user without a place yet.
  final int? place;
  final Widget avatar;
  final String name;

  /// Small text below the name.
  final String? detail;
  final String score;
  final bool isMe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    final skin = AppSkin.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: isMe ? skin.palette.tint : Colors.transparent,
      borderRadius: skin.controlRadius,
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
