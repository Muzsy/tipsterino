import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

/// Every date and time on screen, in local time. The order, the words and the
/// 12 or 24 hour clock come from the language of the app.
extension DateLabels on AppLocalizations {
  /// Day and time, with the year only when it is not this year.
  String dateTime(DateTime time) {
    final local = time.toLocal();
    final day = local.year == DateTime.now().year
        ? DateFormat.MMMEd(localeName)
        : DateFormat.yMMMEd(localeName);
    return day.add_jm().format(local);
  }

  String time(DateTime time) =>
      DateFormat.jm(localeName).format(time.toLocal());

  /// Short, for a button.
  String day(DateTime day) => DateFormat.MMMEd(localeName).format(day);

  /// In full, for a title.
  String fullDay(DateTime day) => DateFormat.MMMMEEEEd(localeName).format(day);
}
