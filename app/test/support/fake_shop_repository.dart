import 'package:tipsterino/src/features/shop/data/shop_repository.dart';
import 'package:tipsterino/src/features/shop/domain/shop.dart';
import 'package:tipsterino/src/features/shop/domain/ticket_rescue.dart';

/// Behaves like the shop of the server, with one product of each kind and one
/// that this version of the app does not know.
class FakeShopRepository implements ShopRepository {
  int balance = 12;
  final prices = {
    'phrases_banter': 5,
    'celebration_confetti': 10,
    'card_night': 10,
    'new_thing': 1,
  };
  final owned = <String>{};
  final used = <String>{};
  final rewards = <String, int>{};
  final phrases = <({String challengeId, ChallengePhrase phrase})>[];
  bool fails = false;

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
      },
      'items': [
        for (final MapEntry(key: code, value: price) in prices.entries)
          {
            'code': code,
            'kind': 'something',
            'price': price,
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
    if (product.kind != ShopItemKind.phrases) used.add(product.code);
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
  Future<bool> sendPhrase(String challengeId, ChallengePhrase phrase) async {
    phrases.add((challengeId: challengeId, phrase: phrase));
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
