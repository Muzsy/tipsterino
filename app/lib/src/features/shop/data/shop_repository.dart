import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/shop.dart';
import '../domain/ticket_rescue.dart';

abstract class ShopRepository {
  /// Null while the shop is switched off.
  Future<Shop?> fetch();

  /// Repeating the call is safe. [price] is what the user saw.
  Future<PurchaseResult> buy(ShopProduct product, {required int price});

  /// Shows a bought [product] to others, or the plain one for null.
  Future<void> use(ShopItemKind kind, ShopProduct? product);

  /// The points the user got for a finished game. [id] is that of the round for
  /// a team match.
  Future<int> fetchReward(RewardedGame game, String id);

  /// Whether it was sent. One can be sent to each challenge.
  Future<bool> sendPhrase(String challengeId, ChallengePhrase phrase);

  /// Null for a ticket that cannot be rescued.
  Future<TicketRescue?> fetchRescue(String ticketId);

  /// Whether the TippCoin came. Repeating the call is safe. [price] is what the
  /// user saw.
  Future<bool> rescue(String ticketId, {required int price});
}

class SupabaseShopRepository implements ShopRepository {
  const SupabaseShopRepository(this._client);

  static const _timeout = Duration(seconds: 15);

  final SupabaseClient _client;

  @override
  Future<Shop?> fetch() async {
    final row = await _client
        .rpc<Map<String, dynamic>?>('get_shop')
        .timeout(_timeout);
    return row == null ? null : Shop.fromMap(row);
  }

  @override
  Future<PurchaseResult> buy(ShopProduct product, {required int price}) async {
    final answer = await _client
        .rpc<Map<String, dynamic>>(
          'buy_shop_item',
          params: {'p_code': product.code, 'p_price': price},
        )
        .timeout(_timeout);
    if (answer['status'] == 'bought') return PurchaseResult.bought;
    return switch (answer['reason']) {
      'price_changed' => PurchaseResult.priceChanged,
      'not_enough' => PurchaseResult.notEnough,
      _ => PurchaseResult.notAvailable,
    };
  }

  @override
  Future<void> use(ShopItemKind kind, ShopProduct? product) => _client
      .rpc<void>(
        'use_shop_item',
        params: {'p_kind': kind.code, 'p_code': product?.code},
      )
      .timeout(_timeout);

  @override
  Future<int> fetchReward(RewardedGame game, String id) async =>
      await _client
          .rpc<int?>(
            'get_shop_reward',
            params: {'p_type': game.code, 'p_game_id': id},
          )
          .timeout(_timeout) ??
      0;

  @override
  Future<bool> sendPhrase(String challengeId, ChallengePhrase phrase) async {
    final answer = await _client
        .rpc<Map<String, dynamic>>(
          'send_challenge_phrase',
          params: {'p_challenge_id': challengeId, 'p_phrase': phrase.code},
        )
        .timeout(_timeout);
    return answer['status'] == 'sent';
  }

  @override
  Future<TicketRescue?> fetchRescue(String ticketId) async {
    final row = await _client
        .rpc<Map<String, dynamic>?>(
          'get_ticket_rescue',
          params: {'p_ticket_id': ticketId},
        )
        .timeout(_timeout);
    return row == null ? null : TicketRescue.tryParse(row);
  }

  @override
  Future<bool> rescue(String ticketId, {required int price}) async {
    final answer = await _client
        .rpc<Map<String, dynamic>>(
          'rescue_ticket',
          params: {'p_ticket_id': ticketId, 'p_price': price},
        )
        .timeout(_timeout);
    return answer['status'] == 'rescued';
  }
}
