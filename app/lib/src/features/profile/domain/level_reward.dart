/// A title and a frame around the avatar for reaching a level. Later ones have a
/// richer frame, see `LevelFrame`.
enum LevelReward {
  substitute(3),
  starter(5),
  captain(10),
  playmaker(15),
  international(20),
  clubLegend(30),
  hallOfFame(50);

  const LevelReward(this.level);

  /// The first level that has it.
  final int level;

  /// The highest one reached. Null on the first levels.
  static LevelReward? at(int level) =>
      values.where((reward) => reward.level <= level).lastOrNull;

  /// The next one to reach. Null after the last one.
  static LevelReward? after(int level) =>
      values.where((reward) => reward.level > level).firstOrNull;
}
