import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/membership.dart';

extension MembershipLabels on AppLocalizations {
  /// Like "690 Ft" or "€2.49".
  String money(num amount, String currency) => NumberFormat.simpleCurrency(
    locale: localeName,
    name: currency,
    decimalDigits: amount == amount.roundToDouble() ? 0 : 2,
  ).format(amount);

  String longDay(DateTime time) => DateFormat.yMMMMd(localeName).format(time);

  String membershipError(Object error) => switch (error) {
    MembershipRefused(reason: 'already_member') => membership_error_member,
    MembershipRefused(reason: 'too_late') => membership_error_too_late,
    MembershipRefused(reason: 'not_available') => membership_unavailable,
    MembershipRefused(reason: 'rate_limited') => teams_error_rate_limited,
    _ => unknown_error_try_again,
  };
}
