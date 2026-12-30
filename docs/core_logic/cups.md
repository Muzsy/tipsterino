# Baráti kupa

Egy játékos kupát indít a barátainak: hetente vagy naponta mindenki ugyanazokra a meccsekre tippel, a legtöbb pont nyer, és a győztes neve felkerül a kupára. Pontozása a kihívásé (`docs/core_logic/challenges.md`): a találat a tipp oddsát éri. Tét és nevezési díj nincs, a kupáért XP, TippCoin és TippDuck nem jár. **Ez a Stripe feltétele is, nyereményt ne köss hozzá.**

Beszállni mindig ingyenes. Indítani mindenki tud; ha a klubtagság be van kapcsolva, csak a klubtagok (`docs/core_logic/membership.md`).

## Be- és kikapcsolás
| `app_settings` kulcs | Alapérték | Mit állít |
| --- | --- | --- |
| `cups_enabled` | 0 | 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `cup_min_players`, `cup_max_players` | 4, 16 | létszám a szervezővel együtt |
| `cup_week_matches`, `cup_day_matches` | 5, 3 | meccsek száma egy fordulóban |
| `cups_per_organiser` | 2 | ennyi be nem fejezett kupát szervezhet egy játékos |
| `beta_perk_notice_enabled` | 0 | egyszeri jelzés a bétában: 0 = ki, 1 = be, 2 = csak a tesztelőknek |
| `cup_waiting_days` | 14 | ennyi nap után marad el az a kupa, amelyhez nem jött össze a létszám |

A kupa szövege az ÁSZF-ben, a tájékoztatóban és a fióktörlési oldalon benne van. Bekapcsolás előtt ezeket az oldalakat is ki kell adni.

## Béta és klubtagság
- **Béta** (`membership_enabled` = 0): mindenki ingyen indíthat. Az Új kupa oldal ezt fiókonként egyszer, egy rövid sorban jelzi (`take_beta_perk_notice()`, `beta_perk_notice_seen` tábla).
- **Klubtagság mellett:** aki nem tag, az indítógombokon a „Klubtagoknak” feliratot látja, és koppintásra a Klubtagság oldalra jut (`StartCupLabel`). A bétajelzés ilyenkor nem jön elő.

## Menete
- A szervező nevet, egy rajzot a négyből, ritmust és hosszt választ: 2, 4 vagy 6 hét, illetve 5, 7 vagy 14 játéknap.
- Appon belül barátot, illetve a kupa korábbi kiadásának játékosát hívhatja meg. Mindenki más a linkkel jön (`docs/core_logic/invites.md`), ennek kódja a `cups.code`.
- Az első forduló akkor nyílik, amikor megvan a minimális létszám. Beszállni az első forduló zárásáig lehet.
- Heti forduló kedd 10:00 és csütörtök között nyílik, a hétvégi meccsekből. Napi forduló előző nap 10:00-tól, a másnap 10:00 után kezdődő meccsekből. Az idők budapestiek.
- Ha egy héten vagy napon nincs elég meccs, az kimarad, és a kupa ennyivel tovább tart.
- Az odds a nyitáskor rögzül. A tipp az első meccs zárásáig módosítható, mindegyik meccsre kell. A többiek tippje a meccs kezdése után kerül ki a szerverről.
- Ha a szervező az első forduló zárása előtt lép ki, a kupa elmarad. Később nélküle megy tovább.

## Állás
- Kihagyott forduló 0 pont.
- Heti kupában a leggyengébb lezárt forduló, napiban minden megkezdett hét fordulóból egy nem számít, amint egynél több lezárt forduló van.
- Egyenlő pontnál a több találat dönt, utána közös a győzelem. Találat nélkül senki nem nyer.
- A szervező indíthatja a következő kiadást: ugyanaz a név és kupa, a régi játékosok meghívót kapnak, a korábbi győztesek a kupán maradnak.

## Hol látszik
- App: `app/lib/src/features/cups`. A „Játék” fülön a futó kupák, a meghívók és az új kupa; a profilon a megnyert kupák.
- Események (`type = 'cup'`): `invited`, `started`, `won`, `over` (az `amount` a helyezés), `called_off`. Az app csak azt mutatja, amelyiknek a kódját ismeri.
- Push csak emlékeztetőként megy, a naponta legfeljebb egy közös emlékeztetőben (`docs/core_logic/push.md`).

## Szerver
Migráció: `20261229180000_friend_cups.sql`, ellenőrzés: `supabase/sql_checks/cups_checks.sql`. A fordulókat az `open_cup_rounds()` nyitja negyedóránként, és a `settle_cup_rounds()` zárja ötpercenként. A táblákhoz a kliens nem fér hozzá, csak a függvényekhez.

## Ismert hiány
A kupa nevét nem lehet jelenteni. A név csak a meghívottaknak és a link birtokosainak látszik.
