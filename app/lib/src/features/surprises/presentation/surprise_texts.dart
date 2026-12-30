import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/banner_calendar.dart';

extension SurpriseTexts on AppLocalizations {
  BannerCalendar get bannerCalendar => BannerCalendar(
    names: surprise_names,
    players: surprise_players,
    sentences: surprise_sentences,
    days: surprise_days,
  );

  List<String> get hiddenNames => surprise_names.split('|');

  /// What the robot says to each poke before the last one.
  List<String> get robotPoked => surprise_robot_poked.split('\n');

  String get robotSecret {
    final [first, second, third] = hiddenNames;
    return surprise_robot_secret(first, second, third);
  }

  List<String> get robotAgain => surprise_robot_again.split('\n');

  List<String> get robotKind => surprise_robot_kind.split('\n');
}
