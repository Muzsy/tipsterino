import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';
import 'package:tipsterino/src/features/safety/data/safety_repository.dart';

/// Everything reported about one message, profile or team name. It is decided
/// at once.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.createdAt,
    required this.target,
    required this.content,
    required this.user,
    required this.entries,
    required this.canAct,
    required this.canRemove,
    required this.earlierDecisions,
    this.resolvedAt,
    this.isDismissed = false,
    this.resolvedBy,
  });

  factory ContentReport.fromMap(Map<String, dynamic> map) => ContentReport(
    id: map['id'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
    target: ReportTarget.values.firstWhere(
      (target) => target.value == map['target_type'],
    ),
    content: map['content'] as String,
    user: FriendProfile.fromMap(map['user'] as Map<String, dynamic>),
    entries: [
      for (final entry
          in (map['entries'] as List<dynamic>).cast<Map<String, dynamic>>())
        ReportEntry.fromMap(entry),
    ],
    canAct: map['can_act'] as bool,
    canRemove: map['can_remove'] as bool,
    earlierDecisions: map['earlier_decisions'] as int,
    resolvedAt: switch (map['resolved_at']) {
      final String time => DateTime.parse(time),
      _ => null,
    },
    isDismissed: map['resolution'] == 'dismissed',
    resolvedBy: map['resolved_by'] as String?,
  );

  /// Of the first report.
  final String id;
  final DateTime createdAt;
  final ReportTarget target;

  /// The message or the name, as it was when reported.
  final String content;

  /// Who is reported.
  final FriendProfile user;
  final List<ReportEntry> entries;

  /// Whether the signed-in user may take measures against [user].
  final bool canAct;

  /// Whether there is still a message to delete.
  final bool canRemove;
  final int earlierDecisions;

  /// Null while open.
  final DateTime? resolvedAt;
  final bool isDismissed;
  final String? resolvedBy;
}

class ReportEntry {
  const ReportEntry({required this.reason, this.note, this.reporter});

  factory ReportEntry.fromMap(Map<String, dynamic> map) => ReportEntry(
    reason: ReportReason.values.firstWhere(
      (reason) => reason.value == map['reason'],
    ),
    note: map['note'] as String?,
    reporter: map['reporter'] as String?,
  );

  final ReportReason reason;
  final String? note;

  /// Null for moderators, and after the reporter deleted their account.
  final String? reporter;
}
