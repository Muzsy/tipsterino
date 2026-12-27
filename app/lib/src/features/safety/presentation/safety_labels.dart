import 'package:tipsterino/l10n/app_localizations.dart';

import '../data/safety_repository.dart';

extension SafetyLabels on AppLocalizations {
  String reportReason(ReportReason reason) => switch (reason) {
    ReportReason.spam => safety_report_reason_spam,
    ReportReason.offensive => safety_report_reason_offensive,
    ReportReason.offTopic => safety_report_reason_off_topic,
    ReportReason.other => safety_report_reason_other,
  };
}
