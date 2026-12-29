import 'package:intl/intl.dart';

import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/gift.dart';

extension GiftLabels on AppLocalizations {
  String giftName(Gift gift) => gift_name(gift.name);

  String giftMonth(DateTime month) => DateFormat.MMMM(localeName).format(month);
}
