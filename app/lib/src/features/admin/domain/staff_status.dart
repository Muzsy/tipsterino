/// What the signed-in user may do on the admin page, and what waits there.
class StaffStatus {
  const StaffStatus({
    this.isStaff = false,
    this.isAdmin = false,
    this.openReports = 0,
    this.unsentEmails = 0,
  });

  factory StaffStatus.fromMap(Map<String, dynamic> map) => StaffStatus(
    isStaff: map['role'] != null,
    isAdmin: map['role'] == 'admin',
    openReports: map['open_reports'] as int,
    unsentEmails: map['unsent_emails'] as int,
  );

  /// Admin or moderator.
  final bool isStaff;
  final bool isAdmin;
  final int openReports;

  /// Decisions the user has not been told about by email yet.
  final int unsentEmails;
}
