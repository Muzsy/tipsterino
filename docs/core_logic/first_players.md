# Őskacsa: az első játékosok meze és jelvénye

Angolul OG Duck. Az első játékosok ajándéka, később senki nem veheti meg. Csak dísz: pont, TippCoin, XP vagy más előny nem jár érte.

**Kapcsoló:** `first_players_enabled` (0 = lezárva, alapérték; 1 = nyitva; 2 = csak a tesztelőknek). **Felső határ:** `first_players_max` (1000), bármikor átírható.

## Ki kapja
- Amíg nyitva van, mindenki, aki legalább egyszer tippelt: szelvényen, kihívásban, csapatmeccsen, kupában vagy a gép ellen. A napi kérdés nem számít tippnek.
- A felső határnál magától leáll, a határ emelésével folytatódik.
- **Lezárás:** a kapcsoló 0-ra állítása előbb odaadja azoknak, akik nyitva tartás alatt tippeltek, de azóta nem léptek be. Akinek már van, annál örökre megmarad, és továbbra is látszik.
- Számot vagy határidőt a játékosnak sehol nem írunk ki.

## Mit lát a játékos
1. A kezdőlapon megjelenik egy jégtömb: „Van itt valaki!”
2. Három koppintásra széttörik (`open_first_player`). Innentől az övé a mez, és a jelvény mindenkinek látszik a profilján. Addig senki nem látja egyiket sem. Kikapcsolt animációval mozgás nélkül törik szét.
3. A mezt azonnal felveheti, vagy később a profilján lévő kártyáról és a boltból. A boltban csak a tulajdonosa látja, ár nélkül.

A mez az `own_shirt_enabled` kapcsolóval látszik, de bolt nélkül is. Ha a mezek ki vannak kapcsolva, csak a jelvény marad. Letiltott játékosok egymásét nem látják. Privát profilon is látszik, ahogy a klubtag jelvény.

## Hol van
- `first_players` tábla: ki kapta meg, és mikor törte fel a jeget (`opened_at`). A fiókkal együtt törlődik.
- A mez a `user_items` táblában a `shirt_og` tétel, a viselete a `shop_looks.shirt` mezőben. A `shop_items_og_not_sold` megszorítás miatt nem tehető eladóvá.
- `get_my_first_player()` (odaadja, ha jár), `open_first_player(p_wear)`, `is_first_player(p_user_id)`.
- App: `features/first_players`. A mez rajza (`scripts/ready_shirts/og.svg`, lásd `shirts.md`) minden kinézetben azonos, szám helyett OG áll rajta, és nem színezhető át. A kacsa és a jelvény kinézetenként más: `play/og_duck.svg`, `og_badge.svg`, kicsiben `og_badge_small.svg`.

## Ellenőrzés
`supabase/sql_checks/first_players_checks.sql`, `app/test/widget/first_players_test.dart`
