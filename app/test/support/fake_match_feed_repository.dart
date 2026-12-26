import 'package:tipsterino/src/features/match_feed/data/match_feed_repository.dart';
import 'package:tipsterino/src/features/match_feed/domain/match_card.dart';

class FakeMatchFeedRepository implements MatchFeedRepository {
  List<FeedCard> cards = [];
  bool isShared = true;
  int loads = 0;

  /// What the server answers to a reaction, or an exception to throw.
  Object answer = true;
  final List<({int fixtureId, String friendId, TipReaction? reaction})> sent =
      [];

  @override
  Future<List<FeedCard>> fetchAll() async {
    loads++;
    return cards;
  }

  @override
  Future<bool> react({
    required int fixtureId,
    required String friendId,
    required TipReaction? reaction,
  }) async {
    sent.add((fixtureId: fixtureId, friendId: friendId, reaction: reaction));
    if (answer is Exception) throw answer;
    return answer as bool;
  }

  @override
  Future<bool> fetchTipsShared() async => isShared;

  @override
  Future<void> setTipsShared({required bool isShared}) async {
    if (answer is Exception) throw answer;
    this.isShared = isShared;
  }
}
