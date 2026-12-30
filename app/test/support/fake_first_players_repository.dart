import 'package:tipsterino/src/features/first_players/first_players.dart';

class FakeFirstPlayersRepository implements FirstPlayersRepository {
  /// Whether it waits for "me" in the ice, null when they have not got it.
  bool? isNew;

  /// Others with the badge.
  final owners = <String>{};
  final opened = <bool>[];

  @override
  Future<bool?> fetchMine() async => isNew;

  @override
  Future<void> open({required bool isWorn}) async {
    isNew = false;
    opened.add(isWorn);
  }

  @override
  Future<bool> hasBadge(String userId) async =>
      userId == 'me' ? isNew == false : owners.contains(userId);
}
