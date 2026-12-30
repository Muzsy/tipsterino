import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/shop.dart';

extension ShopLabels on AppLocalizations {
  String shopKind(ShopItemKind kind) => switch (kind) {
    ShopItemKind.shirt => shop_shirts,
    ShopItemKind.emoji => shop_emoji,
    ShopItemKind.celebration => shop_celebrations,
    ShopItemKind.challengeCard => shop_cards,
    ShopItemKind.teamCrest => shop_crests,
  };

  String shopKindHint(ShopItemKind kind) => switch (kind) {
    ShopItemKind.shirt => shop_shirts_hint,
    ShopItemKind.emoji => shop_emoji_hint,
    ShopItemKind.celebration => shop_celebrations_hint,
    ShopItemKind.challengeCard => shop_cards_hint,
    ShopItemKind.teamCrest => shop_crests_hint,
  };

  String shopProduct(ShopProduct product) => switch (product) {
    ShopProduct.celebrationConfetti => shop_celebration_confetti,
    ShopProduct.celebrationFireworks => shop_celebration_fireworks,
    ShopProduct.celebrationSmash => shop_celebration_smash,
    ShopProduct.cardNight => shop_card_night,
    ShopProduct.cardDerby => shop_card_derby,
    ShopProduct.cardFinal => shop_card_final,
    ShopProduct.cardCrowd => shop_card_crowd,
    ShopProduct.crestFire => shop_crest_fire,
    ShopProduct.crestBolt => shop_crest_bolt,
    ShopProduct.crestPaw => shop_crest_paw,
    ShopProduct.crestRocket => shop_crest_rocket,
    ShopProduct.crestAnchor => shop_crest_anchor,
    ShopProduct.crestLion => shop_crest_lion,
    ShopProduct.crestWolf => shop_crest_wolf,
    ShopProduct.crestBear => shop_crest_bear,
    ShopProduct.crestEagle => shop_crest_eagle,
    ShopProduct.crestShark => shop_crest_shark,
    ShopProduct.crestFox => shop_crest_fox,
    ShopProduct.crestTiger => shop_crest_tiger,
    ShopProduct.crestBoar => shop_crest_boar,
    ShopProduct.crestDragon => shop_crest_dragon,
    ShopProduct.crestOctopus => shop_crest_octopus,
    ShopProduct.shirtOg => og_name,
    ShopProduct.shirtTiger => shop_shirt_tiger,
    ShopProduct.shirtGalaxy => shop_shirt_galaxy,
    ShopProduct.shirtFlames => shop_shirt_flames,
    ShopProduct.shirtRetro => shop_shirt_retro,
    ShopProduct.shirtIce => shop_shirt_ice,
    ShopProduct.shirtNineties => shop_shirt_nineties,
    ShopProduct.emojiJoy => shop_emoji_joy,
    ShopProduct.emojiMad => shop_emoji_mad,
    ShopProduct.emojiMatch => shop_emoji_match,
  };

  String shopEmoji(ShopEmoji emoji) => switch (emoji) {
    ShopEmoji.wink => emoji_wink,
    ShopEmoji.highFive => emoji_high_five,
    ShopEmoji.laugh => emoji_laugh,
    ShopEmoji.cool => emoji_cool,
    ShopEmoji.love => emoji_love,
    ShopEmoji.king => emoji_king,
    ShopEmoji.party => emoji_party,
    ShopEmoji.cheeky => emoji_cheeky,
    ShopEmoji.cry => emoji_cry,
    ShopEmoji.angry => emoji_angry,
    ShopEmoji.shock => emoji_shock,
    ShopEmoji.dizzy => emoji_dizzy,
    ShopEmoji.nervous => emoji_nervous,
    ShopEmoji.sleepy => emoji_sleepy,
    ShopEmoji.redCard => emoji_red_card,
    ShopEmoji.yellowCard => emoji_yellow_card,
    ShopEmoji.whistle => emoji_whistle,
    ShopEmoji.gloves => emoji_gloves,
    ShopEmoji.fan => emoji_fan,
    ShopEmoji.onFire => emoji_on_fire,
  };
}
