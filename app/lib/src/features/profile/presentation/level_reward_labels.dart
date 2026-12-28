import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/level_reward.dart';

String levelRewardTitle(AppLocalizations loc, LevelReward reward) =>
    switch (reward) {
      LevelReward.substitute => loc.level_title_substitute,
      LevelReward.starter => loc.level_title_starter,
      LevelReward.captain => loc.level_title_captain,
      LevelReward.playmaker => loc.level_title_playmaker,
      LevelReward.international => loc.level_title_international,
      LevelReward.clubLegend => loc.level_title_club_legend,
      LevelReward.hallOfFame => loc.level_title_hall_of_fame,
    };
