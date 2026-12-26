import 'package:tipsterino/src/features/leaderboard/data/leaderboard_repository.dart';
import 'package:tipsterino/src/features/leaderboard/domain/leaderboard.dart';

class FakeLeaderboardRepository implements LeaderboardRepository {
  FakeLeaderboardRepository(this.leaderboard);

  Leaderboard leaderboard;
  bool fails = false;
  final queries = <LeaderboardQuery>[];

  @override
  Future<Leaderboard> fetch(LeaderboardQuery query) async {
    queries.add(query);
    if (fails) throw Exception('offline');
    return leaderboard;
  }
}
