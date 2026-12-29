/// The names of the kinds and the codes are what the server sends.
enum ShopItemKind {
  phrases('phrases'),
  challengeCard('challenge_card'),
  celebration('celebration'),

  /// For the whole team of the buyer.
  teamCrest('team_crest');

  const ShopItemKind(this.code);

  final String code;
}

/// Everything this version of the app can draw. What a newer server may sell
/// beside these is left out.
enum ShopProduct {
  phrasesBanter('phrases_banter', ShopItemKind.phrases),
  phrasesPraise('phrases_praise', ShopItemKind.phrases),
  phrasesFans('phrases_fans', ShopItemKind.phrases),
  celebrationConfetti('celebration_confetti', ShopItemKind.celebration),
  celebrationFireworks('celebration_fireworks', ShopItemKind.celebration),
  celebrationScarves('celebration_scarves', ShopItemKind.celebration),
  cardNight('card_night', ShopItemKind.challengeCard),
  cardDerby('card_derby', ShopItemKind.challengeCard),
  cardFinal('card_final', ShopItemKind.challengeCard),
  crestFire('crest_fire', ShopItemKind.teamCrest),
  crestBolt('crest_bolt', ShopItemKind.teamCrest),
  crestPaw('crest_paw', ShopItemKind.teamCrest),
  crestRocket('crest_rocket', ShopItemKind.teamCrest),
  crestAnchor('crest_anchor', ShopItemKind.teamCrest);

  const ShopProduct(this.code, this.kind);

  final String code;
  final ShopItemKind kind;

  static ShopProduct? tryParse(Object? code) =>
      values.where((product) => product.code == code).firstOrNull;
}

/// Ready-made sentences after a challenge.
enum ChallengePhrase {
  free1('free_1', null),
  free2('free_2', null),
  banter1('banter_1', ShopProduct.phrasesBanter),
  banter2('banter_2', ShopProduct.phrasesBanter),
  banter3('banter_3', ShopProduct.phrasesBanter),
  banter4('banter_4', ShopProduct.phrasesBanter),
  praise1('praise_1', ShopProduct.phrasesPraise),
  praise2('praise_2', ShopProduct.phrasesPraise),
  praise3('praise_3', ShopProduct.phrasesPraise),
  praise4('praise_4', ShopProduct.phrasesPraise),
  fans1('fans_1', ShopProduct.phrasesFans),
  fans2('fans_2', ShopProduct.phrasesFans),
  fans3('fans_3', ShopProduct.phrasesFans),
  fans4('fans_4', ShopProduct.phrasesFans);

  const ChallengePhrase(this.code, this.pack);

  final String code;

  /// Null for the ones everybody has.
  final ShopProduct? pack;

  static ChallengePhrase? tryParse(Object? code) =>
      values.where((phrase) => phrase.code == code).firstOrNull;
}

/// What the two players of a challenge show each other, with things from the shop.
class ChallengeStyle {
  const ChallengeStyle({
    this.card,
    this.celebration,
    this.myPhrase,
    this.theirPhrase,
  });

  factory ChallengeStyle.fromMap(Map<String, dynamic> map) => ChallengeStyle(
    card: ShopProduct.tryParse(map['card']),
    celebration: ShopProduct.tryParse(map['celebration']),
    myPhrase: ChallengePhrase.tryParse(map['my_phrase']),
    theirPhrase: ChallengePhrase.tryParse(map['their_phrase']),
  );

  /// Of the challenger.
  final ShopProduct? card;

  /// Of the winner.
  final ShopProduct? celebration;
  final ChallengePhrase? myPhrase;
  final ChallengePhrase? theirPhrase;
}

class ShopItem {
  const ShopItem({
    required this.product,
    required this.price,
    required this.isOwned,
    required this.isUsed,
    required this.canUse,
  });

  final ShopProduct product;
  final int price;
  final bool isOwned;

  /// Whether others see it. Always false for phrases, which are chosen one by one.
  final bool isUsed;

  /// Whether the user can put it on and take it off. The crest of a team is up
  /// to its captain.
  final bool canUse;
}

/// The points of the user and what they can buy. See docs/core_logic/shop.md.
class Shop {
  Shop.fromMap(Map<String, dynamic> map)
    : balance = map['balance'] as int,
      gamePoints = map['game_points'] as int,
      winPoints = map['win_points'] as int,
      challenges = (map['week'] as Map<String, dynamic>)['challenges'] as int,
      maxChallenges =
          (map['week'] as Map<String, dynamic>)['max_challenges'] as int,
      machine = (map['week'] as Map<String, dynamic>)['machine'] as int,
      maxMachine = (map['week'] as Map<String, dynamic>)['max_machine'] as int,
      items = [
        for (final item
            in (map['items'] as List<dynamic>).cast<Map<String, dynamic>>())
          if (ShopProduct.tryParse(item['code']) case final product?)
            ShopItem(
              product: product,
              price: item['price'] as int,
              isOwned: item['is_owned'] as bool,
              isUsed: item['is_used'] as bool,
              canUse: item['can_use'] as bool? ?? true,
            ),
      ];

  final int balance;
  final int gamePoints;

  /// On top of [gamePoints].
  final int winPoints;

  /// Games of this week that brought points, and how many can.
  final int challenges;
  final int maxChallenges;
  final int machine;
  final int maxMachine;
  final List<ShopItem> items;

  bool owns(ShopProduct product) =>
      items.any((item) => item.product == product && item.isOwned);
}

enum PurchaseResult { bought, priceChanged, notEnough, notAvailable }

/// The names on the server of the games that bring points.
enum RewardedGame {
  challenge('challenge'),
  teamMatch('team_match'),
  machine('machine');

  const RewardedGame(this.code);

  final String code;
}
