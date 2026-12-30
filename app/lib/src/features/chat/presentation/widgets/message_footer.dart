import 'package:flutter/material.dart';

import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/shared/l10n/date_labels.dart';

/// When a message was sent, and for an own one whether it was read: one tick
/// once it is sent, two once it is read.
class MessageFooter extends StatelessWidget {
  /// Of somebody else, or without a text.
  const MessageFooter({super.key, required this.sentAt, required this.color})
    : isRead = null,
      readBy = null;

  const MessageFooter.toFriend({
    super.key,
    required this.sentAt,
    required this.color,
    required bool this.isRead,
  }) : readBy = null;

  /// With the number of those who have read it.
  const MessageFooter.toTeam({
    super.key,
    required this.sentAt,
    required this.color,
    required int this.readBy,
  }) : isRead = readBy > 0;

  final DateTime sentAt;
  final Color color;
  final bool? isRead;
  final int? readBy;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isRead = this.isRead;
    final readBy = this.readBy;
    final style = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: color.withValues(alpha: 0.75));
    final time = Text(loc.time(sentAt), style: style);
    if (isRead == null) return time;
    return Tooltip(
      message: !isRead
          ? loc.chat_sent
          : readBy == null
          ? loc.chat_read
          : loc.teams_chat_read_by(readBy),
      triggerMode: TooltipTriggerMode.tap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          time,
          Icon(
            isRead ? Icons.done_all : Icons.done,
            size: 16,
            color: isRead ? color : style?.color,
          ),
          if (isRead && readBy != null)
            ExcludeSemantics(
              child: Text('$readBy', style: style?.copyWith(color: color)),
            ),
        ],
      ),
    );
  }
}
