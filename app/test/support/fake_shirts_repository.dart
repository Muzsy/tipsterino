import 'package:tipsterino/src/features/shirts/shirts.dart';

class FakeShirtsRepository implements ShirtsRepository {
  FakeShirtsRepository({this.myId = 'me'});

  final String myId;

  /// The own designs, by user id.
  Map<String, Shirt> shirts = {};
  bool canDesign = true;

  /// Of the user.
  List<ReadyShirt> ready = [];
  String? worn = ownShirtCode;
  bool fails = false;
  final requests = <List<String>>[];
  final wears = <String?>[];

  Shirt? _shown(String id) => id != myId || worn == ownShirtCode
      ? shirts[id]
      : ReadyShirt.tryParse(worn)?.shirt;

  @override
  Future<Map<String, Shirt>> fetchShirts(List<String> userIds) async {
    requests.add(userIds);
    return {for (final id in userIds) id: ?_shown(id)};
  }

  @override
  Future<MyShirt?> fetchMine() async => (
    shirt: shirts[myId],
    canDesign: canDesign,
    ready: ready,
    worn: worn == ownShirtCode && shirts[myId] == null ? null : worn,
  );

  @override
  Future<bool> save(Shirt shirt) async {
    if (canDesign) {
      shirts[myId] = shirt;
      worn = ownShirtCode;
    }
    return canDesign;
  }

  @override
  Future<void> remove() async {
    shirts.remove(myId);
    worn = null;
  }

  @override
  Future<void> wear(String? code) async {
    wears.add(code);
    if (fails) throw Exception('offline');
    worn = code;
  }
}
