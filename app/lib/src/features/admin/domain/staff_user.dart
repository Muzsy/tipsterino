import 'package:tipsterino/src/features/friends/domain/friend_profile.dart';

/// A row of the user list.
class StaffUserSummary {
  const StaffUserSummary({
    required this.profile,
    required this.createdAt,
    this.isStaff = false,
    this.isSuspended = false,
    this.openReports = 0,
  });

  factory StaffUserSummary.fromMap(Map<String, dynamic> map) =>
      StaffUserSummary(
        profile: FriendProfile.fromMap(map),
        createdAt: DateTime.parse(map['created_at'] as String),
        isStaff: map['role'] != null,
        isSuspended: map['is_suspended'] as bool,
        openReports: map['open_reports'] as int,
      );

  final FriendProfile profile;
  final DateTime createdAt;
  final bool isStaff;
  final bool isSuspended;
  final int openReports;
}

/// One user with everything the admin page shows about them.
class StaffUser {
  const StaffUser({
    required this.profile,
    required this.createdAt,
    this.isModerator = false,
    this.isTester = false,
    this.canAct = true,
    this.isSuspended = false,
    this.suspendedUntil,
    this.teamName,
    this.isCaptain = false,
    this.openReports = 0,
    this.reports = 0,
    this.email,
    this.isEmailConfirmed = false,
    this.lastSignInAt,
    this.balance,
    this.points,
  });

  factory StaffUser.fromMap(Map<String, dynamic> map) => StaffUser(
    profile: FriendProfile.fromMap(map),
    createdAt: DateTime.parse(map['created_at'] as String),
    isModerator: map['role'] == 'moderator',
    isTester: map['is_tester'] == true,
    canAct: map['can_act'] as bool,
    isSuspended: map['is_suspended'] as bool,
    suspendedUntil: _time(map['suspended_until']),
    teamName: map['team_name'] as String?,
    isCaptain: map['is_captain'] as bool,
    openReports: map['open_reports'] as int,
    reports: map['reports'] as int,
    email: map['email'] as String?,
    isEmailConfirmed: map['is_email_confirmed'] == true,
    lastSignInAt: _time(map['last_sign_in_at']),
    balance: map['balance'] as int?,
    points: map['points'] as int?,
  );

  final FriendProfile profile;
  final DateTime createdAt;
  final bool isModerator;

  /// Whether the signed-in user may take measures against this one.
  final bool canAct;
  final bool isSuspended;

  /// Null also for a suspension without an end.
  final DateTime? suspendedUntil;
  final String? teamName;
  final bool isCaptain;
  final int openReports;

  /// Every report so far, closed ones too.
  final int reports;

  // The rest is only for admins.

  /// Sees the features that are switched on for the testers only.
  final bool isTester;
  final String? email;
  final bool isEmailConfirmed;
  final DateTime? lastSignInAt;
  final int? balance;

  /// Points of the shop.
  final int? points;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value) : null;
