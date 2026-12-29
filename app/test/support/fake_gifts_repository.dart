import 'package:tipsterino/src/features/gifts/gifts.dart';

class FakeGiftsRepository implements GiftsRepository {
  List<MonthlyGift> gifts = [];

  /// Of the members, by user id.
  Map<String, int> clubMonths = {};
  bool isBadgeHidden = false;
  int fetches = 0;
  final uses = <(Gift, bool)>[];

  @override
  Future<MyGifts?> fetchMine() async {
    fetches++;
    return MyGifts(
      gifts: gifts,
      clubMonths: clubMonths['me'] ?? 0,
      isMember: clubMonths.containsKey('me'),
      isBadgeHidden: isBadgeHidden,
    );
  }

  @override
  Future<void> use(Gift gift, {required bool isUsed}) async {
    uses.add((gift, isUsed));
    gifts = [
      for (final other in gifts)
        other.gift == gift
            ? MonthlyGift(
                gift: gift,
                month: other.month,
                isOwned: true,
                isUsed: isUsed,
              )
            : other,
    ];
  }

  @override
  Future<int?> fetchClubMonths(String userId) async =>
      userId == 'me' && isBadgeHidden ? null : clubMonths[userId];

  @override
  Future<void> hideBadge({required bool isHidden}) async =>
      isBadgeHidden = isHidden;
}
