import 'package:tipsterino/src/features/shirts/shirts.dart';

class FakeShirtsRepository implements ShirtsRepository {
  FakeShirtsRepository({this.myId = 'me'});

  final String myId;
  Map<String, Shirt> shirts = {};
  bool canDesign = true;
  final requests = <List<String>>[];

  @override
  Future<Map<String, Shirt>> fetchShirts(List<String> userIds) async {
    requests.add(userIds);
    return {for (final id in userIds) id: ?shirts[id]};
  }

  @override
  Future<MyShirt?> fetchMine() async =>
      (shirt: shirts[myId], canDesign: canDesign);

  @override
  Future<bool> save(Shirt shirt) async {
    if (canDesign) shirts[myId] = shirt;
    return canDesign;
  }

  @override
  Future<void> remove() async => shirts.remove(myId);
}
