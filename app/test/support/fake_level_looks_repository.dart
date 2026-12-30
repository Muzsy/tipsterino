import 'package:tipsterino/src/features/profile/data/level_looks_repository.dart';
import 'package:tipsterino/src/features/profile/domain/level_look.dart';

/// Some of the rewards, as the server sends them.
LevelRewards testRewards({
  int level = 6,
  Map<String, dynamic> chosen = const {},
  List<String> badges = const ['first_hit', 'comeback'],
}) => LevelRewards.fromMap({
  'level': level,
  'rewards': [
    for (final (level, kind, code) in [
      (2, 'pin', 'pin_1'),
      (3, 'frame', 'substitute'),
      (4, 'color', 'blue'),
      (5, 'frame', 'starter'),
      (7, 'reaction', 'target'),
      (7, 'reaction', 'goal'),
      (9, 'hat', 'from_a_newer_server'),
      (50, 'frame', 'hall_of_fame'),
    ])
      {'level': level, 'kind': kind, 'code': code},
  ],
  'badges': badges,
  'chosen': {
    'frame': null,
    'title': null,
    'color': null,
    'badges': <String>[],
    ...chosen,
  },
});

class FakeLevelLooksRepository implements LevelLooksRepository {
  LevelRewards? rewards = testRewards();
  Map<String, LevelLook> looks = {};
  final requests = <List<String>>[];
  final saved = <LookChoice>[];

  @override
  Future<Map<String, LevelLook>> fetchLooks(List<String> userIds) async {
    requests.add(userIds);
    return looks;
  }

  @override
  Future<LevelRewards?> fetchRewards() async => rewards;

  @override
  Future<void> save(LookChoice choice) async {
    saved.add(choice);
    if (rewards case final rewards?) {
      this.rewards = LevelRewards(
        level: rewards.level,
        rewards: rewards.rewards,
        badges: rewards.badges,
        chosen: choice,
      );
    }
  }
}
