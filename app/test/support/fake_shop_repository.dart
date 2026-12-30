import 'package:tipsterino/src/features/shop/data/shop_repository.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';
import 'package:tipsterino/src/features/shop/domain/ticket_rescue.dart';

/// Behaves like the shop of the server, with one product of each kind and one
/// that this version of the app does not know.
class FakeShopRepository implements ShopRepository {
  int balance = 12;
  final prices = {
    'emoji_joy': 5,
    'celebration_confetti': 10,
    'card_night': 10,
    'new_thing': 1,
  };

  /// The collection of a product.
  final seasons = <String, String>{};
  final fresh = <String>{};

  /// Things that only their owner still sees.
  final unsold = <String>{};

  /// As in the answer of `get_shop`.
  Map<String, dynamic>? season;
  Map<String, dynamic>? nextSeason;
  final owned = <String>{};
  final used = <String>{};
  final rewards = <String, int>{};
  final emoji = <({String challengeId, ShopEmoji emoji})>[];
  bool fails = false;

  /// Of this week; null while there are no penalty duels.
  int? penalties;

  /// Whether the user is the captain of the team.
  bool isCaptain = true;

  /// The answer of `get_ticket_rescue`.
  Map<String, dynamic>? ticketRescue;

  @override
  Future<Shop?> fetch() async {
    if (fails) throw Exception('offline');
    return Shop.fromMap({
      'balance': balance,
      'game_points': 1,
      'win_points': 1,
      'week': {
        'challenges': 1,
        'max_challenges': 3,
        'max_same_friend': 2,
        'machine': 0,
        'max_machine': 3,
        'penalties': penalties,
        'max_penalties': penalties == null ? null : 3,
      },
      'season': season,
      'next_season': nextSeason,
      'items': [
        for (final MapEntry(key: code, value: price) in prices.entries)
          {
            'code': code,
            'kind': 'something',
            'price': price,
            'season': seasons[code],
            'is_new': fresh.contains(code),
            'is_sold': !unsold.contains(code),
            'is_owned': owned.contains(code),
            'is_used': used.contains(code),
            'can_use': isCaptain || !code.startsWith('crest_'),
          },
      ],
    });
  }

  @override
  Future<PurchaseResult> buy(ShopProduct product, {required int price}) async {
    final current = prices[product.code];
    if (current == null) return PurchaseResult.notAvailable;
    if (current != price) return PurchaseResult.priceChanged;
    if (balance < price) return PurchaseResult.notEnough;
    balance -= price;
    owned.add(product.code);
    if (product.kind != ShopItemKind.emoji) used.add(product.code);
    return PurchaseResult.bought;
  }

  @override
  Future<void> use(ShopItemKind kind, ShopProduct? product) async {
    used.removeWhere((code) => ShopProduct.tryParse(code)?.kind == kind);
    if (product != null) used.add(product.code);
  }

  @override
  Future<int> fetchReward(RewardedGame game, String id) async =>
      rewards['${game.code} $id'] ?? 0;

  @override
  Future<bool> sendEmoji(String challengeId, ShopEmoji emoji) async {
    this.emoji.add((challengeId: challengeId, emoji: emoji));
    return !fails;
  }

  @override
  Future<TicketRescue?> fetchRescue(String ticketId) async =>
      ticketRescue == null ? null : TicketRescue.tryParse(ticketRescue!);

  @override
  Future<bool> rescue(String ticketId, {required int price}) async {
    if (fails) return false;
    balance -= price;
    ticketRescue = {'status': 'used', 'payout': ticketRescue!['payout']};
    return true;
  }
}
