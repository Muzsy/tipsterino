import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// A measure against a user.
enum StaffAction {
  warn('warn'),
  removeContent('remove_content'),
  renameUser('rename_user'),
  renameTeam('rename_team'),
  suspend('suspend'),
  liftSuspension('lift_suspension'),
  adjustBalance('adjust_balance'),
  adjustPoints('adjust_points');

  const StaffAction(this.value);

  /// Name in the database.
  final String value;
}

/// A decision to be made. It may hold several measures.
class DecisionRequest {
  const DecisionRequest({
    required this.userId,
    required this.actions,
    required this.reason,
    this.reportId,
    this.days,
    this.name,
    this.amount,
  });

  final String userId;
  final Set<StaffAction> actions;

  /// The user gets it in the email.
  final String reason;

  /// The report that the decision answers and closes.
  final String? reportId;

  /// Length of a suspension, null without an end.
  final int? days;

  /// The new name of the user or of the team.
  final String? name;

  /// Added to the TippCoins or to the points of the shop, negative to take away.
  final int? amount;
}

/// Why the server refused something the user may do in general.
enum StaffRefusal {
  protected('protected'),
  alreadyResolved('already_resolved'),
  contentGone('content_gone'),
  invalidName('invalid_name'),
  nameTaken('name_taken'),
  noTeam('no_team'),
  insufficientBalance('insufficient_balance'),
  wrongName('wrong_name'),
  outOfRange('out_of_range'),
  conflict('conflict');

  const StaffRefusal(this.value);

  /// Name in the answer of the server.
  final String value;
}

/// A decision that was made.
class StaffDecision {
  const StaffDecision({
    required this.id,
    required this.createdAt,
    required this.user,
    required this.actions,
    required this.reason,
    this.email,
    this.staff,
    this.content,
    this.suspendedUntil,
    this.oldName,
    this.newName,
    this.amount,
    this.notifiedAt,
  });

  factory StaffDecision.fromMap(Map<String, dynamic> map) => StaffDecision(
    id: map['id'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
    user: FriendProfile.fromMap(map['user'] as Map<String, dynamic>),
    actions: {
      for (final action in StaffAction.values)
        if ((map['actions'] as List<dynamic>).contains(action.value)) action,
    },
    reason: map['reason'] as String,
    email: map['email'] as String?,
    staff: map['staff'] as String?,
    content: map['content'] as String?,
    suspendedUntil: _time(map['suspended_until']),
    oldName: map['old_name'] as String?,
    newName: map['new_name'] as String?,
    amount: map['amount'] as int?,
    notifiedAt: _time(map['notified_at']),
  );

  final String id;
  final DateTime createdAt;
  final FriendProfile user;
  final Set<StaffAction> actions;
  final String reason;

  /// Address of [user], only for admins.
  final String? email;

  /// Who decided, null after they deleted their account.
  final String? staff;

  /// What was reported, null without a report.
  final String? content;

  /// Null for a suspension without an end.
  final DateTime? suspendedUntil;
  final String? oldName;
  final String? newName;
  final int? amount;

  /// When the email about it was sent.
  final DateTime? notifiedAt;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value) : null;
