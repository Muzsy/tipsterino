import 'package:tipsterino/l10n/app_localizations.dart';
import 'package:tipsterino/src/features/bets/presentation/bet_labels.dart';
import 'package:tipsterino/src/features/match_feed/presentation/widgets/reaction_icon.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';

import '../domain/level_look.dart';

extension LevelRewardLabels on AppLocalizations {
  String frameTitle(LevelFrameKind frame) => switch (frame) {
    LevelFrameKind.substitute => level_title_substitute,
    LevelFrameKind.starter => level_title_starter,
    LevelFrameKind.captain => level_title_captain,
    LevelFrameKind.playmaker => level_title_playmaker,
    LevelFrameKind.international => level_title_international,
    LevelFrameKind.clubLegend => level_title_club_legend,
    LevelFrameKind.hallOfFame => level_title_hall_of_fame,
  };

  /// The title that a user wears, numbered from the second stage.
  String? lookTitle(LevelLook? look) => switch (look) {
    LevelLook(:final title?, :final stage?) when stage > 1 => level_title_stage(
      frameTitle(title),
      stage,
    ),
    LevelLook(:final title?) => frameTitle(title),
    _ => null,
  };

  /// How much XP is missing until [level].
  String xpToLevel(int xp, int level) =>
      profile_xp_to_level(number(xp), level, _article(level));

  String levelReached(int level) =>
      profile_level_reached(level, _article(level));

  /// How the number starts in Hungarian, for its article: egy, öt, ezer.
  static String _article(int level) =>
      RegExp(r'^(1|5\d*|1\d{3})$').hasMatch('$level') ? 'vowel' : 'other';

  String frameColor(FrameColor color) => level_color(color.name);

  String levelReward(LevelReward reward) => switch (reward) {
    FrameReward(:final frame) => level_reward_frame(frameTitle(frame)),
    ColorReward(:final color) => level_reward_color(frameColor(color)),
    ReactionReward(:final reaction) => level_reward_reaction(
      ReactionIcon.label(this, reaction),
    ),
    PinReward(:final count) => level_reward_pin(count),
  };
}
