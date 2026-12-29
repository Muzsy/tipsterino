import 'package:tipsterino/l10n/app_localizations.dart';

import '../domain/shop.dart';

extension ShopLabels on AppLocalizations {
  String shopKind(ShopItemKind kind) => switch (kind) {
    ShopItemKind.phrases => shop_phrases,
    ShopItemKind.celebration => shop_celebrations,
    ShopItemKind.challengeCard => shop_cards,
    ShopItemKind.teamCrest => shop_crests,
  };

  String shopKindHint(ShopItemKind kind) => switch (kind) {
    ShopItemKind.phrases => shop_phrases_hint,
    ShopItemKind.celebration => shop_celebrations_hint,
    ShopItemKind.challengeCard => shop_cards_hint,
    ShopItemKind.teamCrest => shop_crests_hint,
  };

  String shopProduct(ShopProduct product) => switch (product) {
    ShopProduct.phrasesBanter => shop_phrases_banter,
    ShopProduct.phrasesPraise => shop_phrases_praise,
    ShopProduct.phrasesFans => shop_phrases_fans,
    ShopProduct.celebrationConfetti => shop_celebration_confetti,
    ShopProduct.celebrationFireworks => shop_celebration_fireworks,
    ShopProduct.celebrationScarves => shop_celebration_scarves,
    ShopProduct.cardNight => shop_card_night,
    ShopProduct.cardDerby => shop_card_derby,
    ShopProduct.cardFinal => shop_card_final,
    ShopProduct.crestFire => shop_crest_fire,
    ShopProduct.crestBolt => shop_crest_bolt,
    ShopProduct.crestPaw => shop_crest_paw,
    ShopProduct.crestRocket => shop_crest_rocket,
    ShopProduct.crestAnchor => shop_crest_anchor,
  };

  String challengePhrase(ChallengePhrase phrase) => switch (phrase) {
    ChallengePhrase.free1 => phrase_free_1,
    ChallengePhrase.free2 => phrase_free_2,
    ChallengePhrase.banter1 => phrase_banter_1,
    ChallengePhrase.banter2 => phrase_banter_2,
    ChallengePhrase.banter3 => phrase_banter_3,
    ChallengePhrase.banter4 => phrase_banter_4,
    ChallengePhrase.praise1 => phrase_praise_1,
    ChallengePhrase.praise2 => phrase_praise_2,
    ChallengePhrase.praise3 => phrase_praise_3,
    ChallengePhrase.praise4 => phrase_praise_4,
    ChallengePhrase.fans1 => phrase_fans_1,
    ChallengePhrase.fans2 => phrase_fans_2,
    ChallengePhrase.fans3 => phrase_fans_3,
    ChallengePhrase.fans4 => phrase_fans_4,
  };
}
