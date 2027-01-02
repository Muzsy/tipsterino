import 'package:tipsterino/src/features/hats/domain/hat.dart';

/// In the order of the shop. The codes are what the server sends.
enum ShopItemKind {
  challengeCard('challenge_card'),
  celebration('celebration'),

  /// For the whole team of the buyer.
  teamCrest('team_crest'),
  shirt('shirt'),
  hat('hat'),
  emoji('emoji');

  const ShopItemKind(this.code);

  final String code;
}

/// Everything this version of the app can draw. What a newer server may sell
/// beside these is left out.
enum ShopProduct {
  celebrationConfetti('celebration_confetti', ShopItemKind.celebration),
  celebrationFireworks('celebration_fireworks', ShopItemKind.celebration),
  celebrationSmash('celebration_smash', ShopItemKind.celebration),
  celebrationSnowballs('celebration_snowballs', ShopItemKind.celebration),
  celebrationPinata('celebration_pinata', ShopItemKind.celebration),
  celebrationTrophy('celebration_trophy', ShopItemKind.celebration),
  celebrationPumpkin('celebration_pumpkin', ShopItemKind.celebration),
  celebrationDucks('celebration_ducks', ShopItemKind.celebration),
  celebrationWave('celebration_wave', ShopItemKind.celebration),
  cardNight('card_night', ShopItemKind.challengeCard),
  cardDerby('card_derby', ShopItemKind.challengeCard),
  cardFinal('card_final', ShopItemKind.challengeCard),
  cardCrowd('card_crowd', ShopItemKind.challengeCard),
  cardSnow('card_snow', ShopItemKind.challengeCard),
  cardCarnival('card_carnival', ShopItemKind.challengeCard),
  cardPodium('card_podium', ShopItemKind.challengeCard),
  cardSpooky('card_spooky', ShopItemKind.challengeCard),
  cardRain('card_rain', ShopItemKind.challengeCard),
  cardStreet('card_street', ShopItemKind.challengeCard),
  crestFire('crest_fire', ShopItemKind.teamCrest),
  crestBolt('crest_bolt', ShopItemKind.teamCrest),
  crestPaw('crest_paw', ShopItemKind.teamCrest),
  crestRocket('crest_rocket', ShopItemKind.teamCrest),
  crestAnchor('crest_anchor', ShopItemKind.teamCrest),
  crestLion('crest_lion', ShopItemKind.teamCrest),
  crestWolf('crest_wolf', ShopItemKind.teamCrest),
  crestBear('crest_bear', ShopItemKind.teamCrest),
  crestEagle('crest_eagle', ShopItemKind.teamCrest),
  crestShark('crest_shark', ShopItemKind.teamCrest),
  crestFox('crest_fox', ShopItemKind.teamCrest),
  crestTiger('crest_tiger', ShopItemKind.teamCrest),
  crestBoar('crest_boar', ShopItemKind.teamCrest),
  crestDragon('crest_dragon', ShopItemKind.teamCrest),
  crestOctopus('crest_octopus', ShopItemKind.teamCrest),

  /// Not sold: only the first players have it.
  shirtOg('shirt_og', ShopItemKind.shirt),
  shirtTiger('shirt_tiger', ShopItemKind.shirt),
  shirtGalaxy('shirt_galaxy', ShopItemKind.shirt),
  shirtFlames('shirt_flames', ShopItemKind.shirt),
  shirtRetro('shirt_retro', ShopItemKind.shirt),
  shirtIce('shirt_ice', ShopItemKind.shirt),
  shirtNineties('shirt_nineties', ShopItemKind.shirt),
  shirtKnit('shirt_knit', ShopItemKind.shirt),
  shirtHarlequin('shirt_harlequin', ShopItemKind.shirt),
  shirtGold('shirt_gold', ShopItemKind.shirt),
  shirtBones('shirt_bones', ShopItemKind.shirt),
  shirtDucky('shirt_ducky', ShopItemKind.shirt),
  shirtMelon('shirt_melon', ShopItemKind.shirt),
  shirtNeon('shirt_neon', ShopItemKind.shirt),
  hatCap('hat_cap', ShopItemKind.hat),
  hatViking('hat_viking', ShopItemKind.hat),
  hatPropeller('hat_propeller', ShopItemKind.hat),
  hatCrown('hat_crown', ShopItemKind.hat),
  hatCowboy('hat_cowboy', ShopItemKind.hat),
  hatChef('hat_chef', ShopItemKind.hat),
  hatBobble('hat_bobble', ShopItemKind.hat),
  hatJester('hat_jester', ShopItemKind.hat),
  hatLaurel('hat_laurel', ShopItemKind.hat),
  hatWitch('hat_witch', ShopItemKind.hat),
  emojiJoy('emoji_joy', ShopItemKind.emoji),
  emojiMad('emoji_mad', ShopItemKind.emoji),
  emojiMatch('emoji_match', ShopItemKind.emoji),
  emojiDuck('emoji_duck', ShopItemKind.emoji);

  const ShopProduct(this.code, this.kind);

  final String code;
  final ShopItemKind kind;

  static ShopProduct? tryParse(Object? code) =>
      values.where((product) => product.code == code).firstOrNull;
}

/// The ball of the logo and the duck with faces. Sent after a challenge and in
/// chats.
enum ShopEmoji {
  wink('free_1', null),
  highFive('free_2', null),
  laugh('joy_1', ShopProduct.emojiJoy),
  cool('joy_2', ShopProduct.emojiJoy),
  love('joy_3', ShopProduct.emojiJoy),
  king('joy_4', ShopProduct.emojiJoy),
  party('joy_5', ShopProduct.emojiJoy),
  cheeky('joy_6', ShopProduct.emojiJoy),
  cry('mad_1', ShopProduct.emojiMad),
  angry('mad_2', ShopProduct.emojiMad),
  shock('mad_3', ShopProduct.emojiMad),
  dizzy('mad_4', ShopProduct.emojiMad),
  nervous('mad_5', ShopProduct.emojiMad),
  sleepy('mad_6', ShopProduct.emojiMad),
  redCard('match_1', ShopProduct.emojiMatch),
  yellowCard('match_2', ShopProduct.emojiMatch),
  whistle('match_3', ShopProduct.emojiMatch),
  gloves('match_4', ShopProduct.emojiMatch),
  fan('match_5', ShopProduct.emojiMatch),
  onFire('match_6', ShopProduct.emojiMatch),
  duckLaugh('duck_1', ShopProduct.emojiDuck),
  duckCool('duck_2', ShopProduct.emojiDuck),
  duckLove('duck_3', ShopProduct.emojiDuck),
  duckCry('duck_4', ShopProduct.emojiDuck),
  duckAngry('duck_5', ShopProduct.emojiDuck),
  duckShock('duck_6', ShopProduct.emojiDuck);

  const ShopEmoji(this.code, this.pack);

  final String code;

  /// Null for the ones everybody has.
  final ShopProduct? pack;

  /// The text of a chat message that is this emoji. The server lets only those
  /// send it who have the pack.
  String get message => ':$code:';

  static ShopEmoji? tryParse(Object? code) =>
      values.where((emoji) => emoji.code == code).firstOrNull;

  static ShopEmoji? ofMessage(String? text) =>
      values.where((emoji) => emoji.message == text).firstOrNull;
}

/// A collection that is sold for some weeks, and comes back every year.
enum ShopSeason {
  snow(ShopProduct.cardSnow, Hat.bobble),
  carnival(ShopProduct.cardCarnival, Hat.jester),
  finals(ShopProduct.cardPodium, Hat.laurel),
  halloween(ShopProduct.cardSpooky, Hat.witch);

  const ShopSeason(this.card, this.hat);

  /// Its things that stand for the whole of it.
  final ShopProduct card;
  final Hat hat;

  /// Null for one that this version cannot draw.
  static ShopSeason? tryParse(Object? code) => values.asNameMap()[code];
}

/// A collection, and its last day while it is sold, or its first day before.
typedef SeasonDay = ({ShopSeason season, DateTime day});

SeasonDay? _seasonDay(Object? map, String day) {
  if (map is! Map<String, dynamic>) return null;
  final season = ShopSeason.tryParse(map['code']);
  return season == null
      ? null
      : (season: season, day: DateTime.parse(map[day] as String));
}

/// What the two players of a challenge show each other, with things from the shop.
class ChallengeStyle {
  const ChallengeStyle({
    this.card,
    this.celebration,
    this.myEmoji,
    this.theirEmoji,
  });

  factory ChallengeStyle.fromMap(Map<String, dynamic> map) => ChallengeStyle(
    card: ShopProduct.tryParse(map['card']),
    celebration: ShopProduct.tryParse(map['celebration']),
    myEmoji: ShopEmoji.tryParse(map['my_phrase']),
    theirEmoji: ShopEmoji.tryParse(map['their_phrase']),
  );

  /// Of the challenger.
  final ShopProduct? card;

  /// Of the winner.
  final ShopProduct? celebration;
  final ShopEmoji? myEmoji;
  final ShopEmoji? theirEmoji;
}

class ShopItem {
  const ShopItem({
    required this.product,
    required this.price,
    required this.isOwned,
    required this.isUsed,
    required this.canUse,
    this.season,
    this.isNew = false,
    this.isSold = true,
  });

  final ShopProduct product;
  final int price;
  final bool isOwned;

  /// Whether others see it. Always false for emoji, which are chosen one by one.
  final bool isUsed;

  /// Whether the user can put it on and take it off. The crest of a team is up
  /// to its captain.
  final bool canUse;

  /// Null for what is sold all year.
  final ShopSeason? season;
  final bool isNew;

  /// False for something that only its owner still sees.
  final bool isSold;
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
      // An older server does not send them.
      penalties = (map['week'] as Map<String, dynamic>)['penalties'] as int?,
      maxPenalties =
          (map['week'] as Map<String, dynamic>)['max_penalties'] as int?,
      season = _seasonDay(map['season'], 'ends_on'),
      nextSeason = _seasonDay(map['next_season'], 'starts_on'),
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
              season: ShopSeason.tryParse(item['season']),
              isNew: item['is_new'] as bool? ?? false,
              isSold: item['is_sold'] as bool? ?? true,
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
  final int? penalties;

  /// Null for who cannot play them.
  final int? maxPenalties;

  /// The one that is sold now, or null between two of them.
  final SeasonDay? season;
  final SeasonDay? nextSeason;
  final List<ShopItem> items;

  bool owns(ShopProduct product) =>
      items.any((item) => item.product == product && item.isOwned);

  /// What the user can send.
  List<ShopEmoji> get emoji => [
    for (final emoji in ShopEmoji.values)
      if (emoji.pack == null || owns(emoji.pack!)) emoji,
  ];
}

enum PurchaseResult { bought, priceChanged, notEnough, notAvailable }

/// The names on the server of the games that bring points.
enum RewardedGame {
  challenge('challenge'),
  teamMatch('team_match'),
  machine('machine'),
  penalty('penalty'),
  moreLess('more_less'),
  cardBattle('card_battle'),
  footballQuiz('football_quiz');

  const RewardedGame(this.code);

  final String code;
}
