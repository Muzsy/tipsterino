# Saját mez

A játékos mezt tervez magának: egy minta a tízből, három szín a tizenkettőből (alap, minta, ujj és gallér) és egy szám 1 és 99 között. A hátán a felhasználóneve áll. Más szöveg vagy kép nem kerülhet rá, ezért nem kell moderálni. Csak kinézet: pontot, XP-t és előnyt nem ad.

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `own_shirt_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |

A mez szövege a tájékoztatóban és a fióktörlési oldalon benne van. Bekapcsolás előtt ezeket az oldalakat is ki kell adni.

## Ki tervezhet
Mindenki; ha a klubtagság be van kapcsolva, csak a klubtagok (`docs/core_logic/membership.md`). Még eldőlhet úgy is, hogy a boltba kerül. Ezt egyetlen helyen kell átírni, a `can_design_shirt()` függvényben; az app a `get_my_shirt()` válaszából tudja meg, a `save_shirt()` pedig ugyanezt ellenőrzi.

- Akinek megszűnik a joga, annak a meze **megmarad**, de átszínezni nem tudja. Levenni és törölni bárki tudja a sajátját.
- Felvenni, cserélni és levenni az Öltözőben lehet (`docs/core_logic/changing_room.md`). Levétel után a terv megmarad (`shirts.is_worn`), törölni a tervezőben lehet; egy viselt kész mez ilyenkor rajta marad.
- A bolt kész mezei (`ReadyShirt`) nem ide kerülnek: a viselt mez kódja a `shop_looks.shirt`, a `get_shirts()` ilyenkor a tervezett mez helyett `product` és `number` értéket ad (`docs/core_logic/shop.md`). Ugyanígy működik az első játékosok meze, de az bolt nélkül is látszik (`docs/core_logic/first_players.md`).

## Hol látszik
Mindenkinek, aki az avatart is látja a bejelentkezett felhasználók közül; letiltott felek között nem.

- profil: az avatar mellett (`ProfilePicture`)
- kihívás fejléce: a két mez egymással szemben. Akinek nincs, az mez ellen nagy avatarral áll ott
- kupa és csapat névsora: kicsiben, csak a szám (`PlayerPicture`). Ha a névsorban senkinek nincs meze, nem foglal helyet
- a kupa győztesénél a kupa mellett, holtversenynél legfeljebb kettő

## Rajz
A saját mez egymásra tett fehér képekből áll (test, minta, ujjak), ezeket az app színezi, a tetején pedig az árnyék és a körvonal van. A képeket (`app/assets/shirts/parts/`) a `node scripts/shirt_parts.mjs` készíti (Playwright kell hozzá). A színek minden kinézetben ugyanazok (`shirt_colors.dart`). A felirat fehér vagy sötétkék, amelyik jobban olvasható, a másik színnel körberajzolva.

**Kész mezek:** `scripts/ready_shirts/<minta>.svg`, kis méretben kevesebb részlettel `<minta>_small.svg`. Átrajzolás vagy új mez után futtasd: `node scripts/ready_shirts.mjs` (Playwright kell hozzá), ez készíti az `app/assets/shirts/` képeit. Azért képek és nem rajzok, mert a böngésző görgetéskor minden képkockán az egész oldalt újrarajzolja, és a részletes rajzoktól akadozott.

**Új minta vagy szín:** a mintát előbb a `scripts/shirt_parts.mjs` fájlban kell megrajzolni; a `shirts` tábla ellenőrzésébe és a `ShirtPattern` vagy `ShirtColor` értékei közé kell felvenni, névvel az ARB-fájlokban. Olyan mezt, amelyet egy régebbi app nem ismer, az app kihagy.

## Szerver
Migráció: `20261229190000_own_shirts.sql`, ellenőrzés: `supabase/sql_checks/shirts_checks.sql`. A táblához a kliens nem fér hozzá, csak a függvényekhez. A `get_shirts()` egy képernyő összes játékosát egy hívásban adja (`BatchLoader`). Fióktörléskor a mez is törlődik.
