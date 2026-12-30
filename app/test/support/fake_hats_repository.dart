import 'package:tipsterino/src/features/hats/hats.dart';

class FakeHatsRepository implements HatsRepository {
  FakeHatsRepository({this.myId = 'me'});

  final String myId;

  /// What the players wear, by user id.
  Map<String, Hat> worn = {};

  /// Of the user.
  List<Hat> owned = [];
  final requests = <List<String>>[];

  @override
  Future<Map<String, Hat>> fetchHats(List<String> userIds) async {
    requests.add(userIds);
    return {for (final id in userIds) id: ?worn[id]};
  }

  @override
  Future<MyHats?> fetchMine() async => (owned: owned, worn: worn[myId]);

  @override
  Future<void> wear(Hat? hat) async {
    if (hat == null) {
      worn.remove(myId);
    } else {
      worn[myId] = hat;
    }
  }
}
