import 'package:tipsterino/src/features/badges/domain/badge.dart';
import 'package:tipsterino/src/features/match_feed/domain/match_card.dart';
import 'package:tipsterino/src/shared/theme/frame_colors.dart';

/// A frame around the avatar, with its title. Later ones are richer.
enum LevelFrameKind {
  substitute('substitute'),
  starter('starter'),
  captain('captain'),
  playmaker('playmaker'),
  international('international'),
  clubLegend('club_legend'),
  hallOfFame('hall_of_fame');

  const LevelFrameKind(this.value);

  /// Name on the server.
  final String value;

  /// Null for one of a newer server.
  static LevelFrameKind? tryParse(Object? value) =>
      values.where((kind) => kind.value == value).firstOrNull;
}

/// What a level gives. See docs/core_logic/xp_and_tasks.md.
sealed class LevelReward {
  const LevelReward(this.level);

  final int level;

  /// Null for a reward that this version does not know.
  static LevelReward? tryParse(Map<String, dynamic> map) {
    final level = map['level'] as int;
    final code = map['code'];
    return switch (map['kind']) {
      'frame' => switch (LevelFrameKind.tryParse(code)) {
        final frame? => FrameReward(level, frame),
        null => null,
      },
      'color' => switch (FrameColor.values.asNameMap()[code]) {
        final color? => ColorReward(level, color),
        null => null,
      },
      'reaction' => switch (TipReaction.values.asNameMap()[code]) {
        final reaction? => ReactionReward(level, reaction),
        null => null,
      },
      'pin' => switch (int.tryParse('$code'.replaceFirst('pin_', ''))) {
        final count? => PinReward(level, count),
        null => null,
      },
      _ => null,
    };
  }
}

class FrameReward extends LevelReward {
  const FrameReward(super.level, this.frame);
  final LevelFrameKind frame;
}

class ColorReward extends LevelReward {
  const ColorReward(super.level, this.color);
  final FrameColor color;
}

class ReactionReward extends LevelReward {
  const ReactionReward(super.level, this.reaction);
  final TipReaction reaction;
}

/// A place for one more pinned badge.
class PinReward extends LevelReward {
  const PinReward(super.level, this.count);

  /// The places together with this one.
  final int count;
}

/// What a user wears.
class LevelLook {
  const LevelLook({
    this.frame,
    this.title,
    this.stage,
    this.plate,
    this.color,
    this.badges = const [],
  });

  /// Parses `worn_look` of the server.
  factory LevelLook.fromMap(Map<String, dynamic> map) => LevelLook(
    frame: LevelFrameKind.tryParse(map['frame']),
    title: LevelFrameKind.tryParse(map['title']),
    stage: map['stage'] as int?,
    plate: map['plate'] as int?,
    color: FrameColor.values.asNameMap()[map['color']],
    badges: parseBadges(map['badges']),
  );

  static List<BadgeCode> parseBadges(Object? codes) => [
    for (final code in codes as List<dynamic>) ?BadgeCode.tryParse('$code'),
  ];

  final LevelFrameKind? frame;
  final LevelFrameKind? title;

  /// Counts every ten levels from the last title.
  final int? stage;

  /// The level, written on the last frame past the level that gave it.
  final int? plate;

  /// Null for the colour of the page.
  final FrameColor? color;

  /// The first one is on the avatar.
  final List<BadgeCode> badges;
}

/// A frame or a title as chosen: the highest one by itself, none, or this one.
class FrameChoice {
  const FrameChoice.highest() : value = null;
  const FrameChoice.none() : value = _none;
  FrameChoice.of(LevelFrameKind kind) : value = kind.value;

  /// Anything unknown is taken as the highest.
  factory FrameChoice.parse(Object? value) => value == _none
      ? const FrameChoice.none()
      : switch (LevelFrameKind.tryParse(value)) {
          final kind? => FrameChoice.of(kind),
          null => const FrameChoice.highest(),
        };

  static const _none = 'none';

  /// As the server stores it.
  final String? value;

  LevelFrameKind? resolve(LevelFrameKind? highest) => switch (value) {
    null => highest,
    _none => null,
    final value => LevelFrameKind.tryParse(value),
  };

  @override
  bool operator ==(Object other) =>
      other is FrameChoice && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

typedef LookChoice = ({
  FrameChoice frame,
  FrameChoice title,
  FrameColor? color,
  List<BadgeCode> badges,
});

/// Everything the levels give, and what the signed-in user has of it.
class LevelRewards {
  const LevelRewards({
    required this.level,
    required this.rewards,
    required this.badges,
    required this.chosen,
  });

  /// Parses the answer of `get_level_rewards`.
  factory LevelRewards.fromMap(Map<String, dynamic> map) {
    final chosen = map['chosen'] as Map<String, dynamic>;
    return LevelRewards(
      level: map['level'] as int,
      rewards: [
        for (final row in map['rewards'] as List<dynamic>)
          ?LevelReward.tryParse(row as Map<String, dynamic>),
      ],
      badges: LevelLook.parseBadges(map['badges']),
      chosen: (
        frame: FrameChoice.parse(chosen['frame']),
        title: FrameChoice.parse(chosen['title']),
        color: FrameColor.values.asNameMap()[chosen['color']],
        badges: LevelLook.parseBadges(chosen['badges']),
      ),
    );
  }

  final int level;

  /// By level.
  final List<LevelReward> rewards;

  /// Earned ones, any of which can be pinned.
  final List<BadgeCode> badges;
  final LookChoice chosen;

  Iterable<T> reached<T extends LevelReward>() =>
      rewards.whereType<T>().where((reward) => reward.level <= level);

  /// How many badges can be pinned.
  int get pins => reached<PinReward>().length;

  /// What the next level with a reward gives. Empty after the last one.
  List<LevelReward> get next {
    final first = rewards.where((reward) => reward.level > level).firstOrNull;
    return [
      for (final reward in rewards)
        if (reward.level == first?.level) reward,
    ];
  }

  /// How the user would look with [choice], like `worn_look` on the server.
  LevelLook wear(LookChoice choice) {
    final top = reached<FrameReward>().lastOrNull;
    final isLast =
        top != null && top == rewards.whereType<FrameReward>().lastOrNull;
    final frame = choice.frame.resolve(top?.frame);
    final title = choice.title.resolve(top?.frame);
    return LevelLook(
      frame: frame,
      title: title,
      stage: isLast && title == top.frame
          ? (level - top.level) ~/ 10 + 1
          : null,
      plate: isLast && frame == top.frame && level > top.level ? level : null,
      color: choice.color,
      badges: choice.badges.take(pins).toList(),
    );
  }
}
