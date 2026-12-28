import 'package:tipsterino/src/features/matches/data/leagues_repository.dart';
import 'package:tipsterino/src/features/matches/domain/league.dart';

class FakeLeaguesRepository implements LeaguesRepository {
  FakeLeaguesRepository([this.leagues = const []]);

  List<League> leagues;
  bool fails = false;

  @override
  Future<List<League>> fetchAll() async {
    if (fails) throw Exception('offline');
    return leagues;
  }
}
